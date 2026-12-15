import fs from "fs";
import path from "path";
import { generateLocalVector } from "./local-embeddings";

export interface DocMetadata {
    scope: "UNIV" | "FAK" | "PRODI";
    jenjang: "S1" | "S2" | "ALL";
    fakultas: string;
    prodi: string;
    kategori: string;
    tahun?: string;
}

export interface VectorRecord {
    id: number;
    fileName: string;
    content: string;
    page: number;
    metadata?: DocMetadata;
    embedding: number[];
}

export interface SearchResult extends VectorRecord {
    score: number;
}

export interface StudentContextFilter {
    jenjang?: string;
    fakultas?: string;
    prodi?: string;
    kategori?: string;
}

export interface SearchOptions {
    topK?: number;
    minScore?: number;
    filter?: StudentContextFilter;
}

const VECTOR_STORE_FILE = path.join(
    process.cwd(),
    "data/vectorstore/academic_vectors.json"
);

let memoryStoreCache: VectorRecord[] | null = null;

const FAKULTAS_ALIAS: Record<string, string> = {
    "SAINS DAN TEKNOLOGI": "FST",
    "ILMU TARBIYAH DAN KEGURUAN": "FITK",
    "DAKWAH DAN KOMUNIKASI": "FDK",
    "USHULUDDIN DAN PEMIKIRAN ISLAM": "FUPI",
    "EKONOMI DAN BISNIS ISLAM": "FEBI",
    "SYARIAH DAN HUKUM": "FSH",
    "ILMU SOSIAL DAN HUMANIORA": "FISHUM",
    "ADAB DAN ILMU BUDAYA": "FADIB",
};

const PRODI_ALIAS: Record<string, string> = {
    "INFORMATIKA": "TIF",
    "TEKNIK INFORMATIKA": "TIF",
    "TEKNIK INDUSTRI": "TIN",
    "SISTEM INFORMASI": "SI",
    "MATEMATIKA": "MTK",
    "FISIKA": "FIS",
    "KIMIA": "KIM",
    "BIOLOGI": "BIO",
};

function normalizeFakultas(raw?: string): string | undefined {
    if (!raw) return undefined;
    const upper = raw.toUpperCase().replace(/^FAKULTAS\s+/, "").trim();
    return FAKULTAS_ALIAS[upper] ?? upper;
}

function normalizeProdi(raw?: string): string | undefined {
    if (!raw) return undefined;
    const upper = raw.toUpperCase().trim();
    return PRODI_ALIAS[upper] ?? upper;
}

function loadVectorStore(): VectorRecord[] {
    if (memoryStoreCache) return memoryStoreCache;

    if (!fs.existsSync(VECTOR_STORE_FILE)) {
        throw new Error(
            `File vector store belum ada di '${VECTOR_STORE_FILE}'. Jalankan 'npm run ingest' terlebih dahulu.`
        );
    }

    const rawData = fs.readFileSync(VECTOR_STORE_FILE, "utf-8");
    memoryStoreCache = JSON.parse(rawData) as VectorRecord[];
    return memoryStoreCache;
}

function parseMetadataFromFileName(fileName: string): DocMetadata {
    const match = fileName.match(/^\[(.*?)\]/);
    if (!match) {
        return {
            scope: "UNIV",
            jenjang: "ALL",
            fakultas: "ALL",
            prodi: "ALL",
            kategori: "UMUM",
        };
    }

    const [scope, jenjang, fakultas, prodi, kategori, tahun] = match[1].split("_");
    return {
        scope: (scope as DocMetadata["scope"]) || "UNIV",
        jenjang: (jenjang as DocMetadata["jenjang"]) || "ALL",
        fakultas: fakultas || "ALL",
        prodi: prodi || "ALL",
        kategori: kategori || "UMUM",
        tahun: tahun === "NODATE" ? undefined : tahun,
    };
}

function dotProduct(vecA: number[], vecB: number[]): number {
    let score = 0;
    const len = Math.min(vecA.length, vecB.length);
    for (let i = 0; i < len; i++) {
        score += vecA[i] * vecB[i];
    }
    return score;
}

function computeKeywordBonus(query: string, content: string): number {
    const stopWords = new Set(["yang", "dan", "di", "ke", "dari", "untuk", "pada", "adalah", "itu", "aja", "apa", "berapa", "bagaimana", "uin", "sunan", "kalijaga"]);
    const tokens = query
        .toLowerCase()
        .replace(/[^a-z0-9\s-]/g, " ")
        .split(/\s+/)
        .filter((t) => t.length >= 3 && !stopWords.has(t));

    if (tokens.length === 0) return 0;

    const lowerContent = content.toLowerCase();
    let matched = 0;
    for (const token of tokens) {
        if (lowerContent.includes(token)) matched++;
    }

    return (matched / tokens.length) * 0.15; // Maksimal bonus +15%
}

export async function searchVectorStore(
    query: string,
    options: SearchOptions = {}
): Promise<SearchResult[]> {
    const { topK = 5, minScore = 0.55, filter } = options;

    let records = loadVectorStore();
    const normFakultas = normalizeFakultas(filter?.fakultas);
    const normProdi = normalizeProdi(filter?.prodi);
    const isAskingSkripsi = /\b(skripsi|tesis|disertasi|proposal|munaqosyah|transliterasi|bab\s+[ivx1-5])\b/i.test(query);

    // 1. Pre-filtering profil mahasiswa & kategori
    records = records.filter((record) => {
        const meta = record.metadata ?? parseMetadataFromFileName(record.fileName);

        // Default jenjang ke S1 jika tidak dispesifikkan agar tidak tercampur S2
        const targetJenjang = filter?.jenjang ?? (/\b(s2|magister|pascasarjana)\b/i.test(query) ? "S2" : "S1");
        if (meta.jenjang !== "ALL" && meta.jenjang !== targetJenjang) {
            return false;
        }

        if (normFakultas && meta.fakultas !== "ALL") {
            if (!normFakultas.includes(meta.fakultas.toUpperCase())) return false;
        }

        if (normProdi && meta.prodi !== "ALL") {
            if (!normProdi.includes(meta.prodi.toUpperCase())) return false;
        }

        if (filter?.kategori && meta.kategori !== "UMUM" && meta.kategori !== filter.kategori) {
            return false;
        }

        // Jangan campur panduan skripsi jika user bertanya aturan akademik umum
        if (!isAskingSkripsi && meta.kategori === "SKRIPSI") {
            return false;
        }

        return true;
    });

    // 2. Hitung vektor query
    const queryVector = await generateLocalVector(query);

    // 3. Hybrid scoring (Semantic + Keyword Bonus + Boost Tahun Terbaru)
    const scoredResults: SearchResult[] = [];
    for (const record of records) {
        const meta = record.metadata ?? parseMetadataFromFileName(record.fileName);
        const semanticScore = dotProduct(queryVector, record.embedding);
        const keywordBonus = computeKeywordBonus(query, record.content);
        const recencyBonus = meta.tahun && Number(meta.tahun) >= 2021 ? 0.03 : 0;

        const finalScore = semanticScore + keywordBonus + recencyBonus;

        if (finalScore >= minScore) {
            scoredResults.push({
                ...record,
                score: Math.min(finalScore, 0.999),
            });
        }
    }

    scoredResults.sort((a, b) => b.score - a.score);

    // 4. Deduplikasi per (fileName + page), BUKAN per fileName saja
    const seenPageKeys = new Set<string>();
    const uniqueResults: SearchResult[] = [];

    for (const result of scoredResults) {
        const key = `${result.fileName}::${result.page}`;
        if (!seenPageKeys.has(key)) {
            uniqueResults.push(result);
            seenPageKeys.add(key);
        }
        if (uniqueResults.length >= topK) break;
    }

    return uniqueResults;
}