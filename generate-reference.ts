import "dotenv/config";
import * as fs from "node:fs";
import { ChatGoogleGenerativeAI } from "@langchain/google-genai";

const llm = new ChatGoogleGenerativeAI({
    model: "gemini-3.5-flash-lite",
    temperature: 0,
    apiKey: process.env.GOOGLE_GENAI_API_KEY,
});

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

// Kompresi ringan khusus buat bahan prompt LLM (tidak mengubah JSON asli)
function compactContext(contexts: string[]): string {
    return contexts
        .map((ctx) => {
            if (!ctx.startsWith("API_RESPONSE:")) return ctx;
            try {
                const jsonPart = JSON.parse(ctx.replace("API_RESPONSE:", "").trim());
                // Hapus uuid & nip biar token turun ~45%
                return (
                    "API_RESPONSE: " +
                    JSON.stringify(jsonPart, (key, val) =>
                        key === "id_kelas" || key === "nip" || key === "nip_dosen" ? undefined : val
                    )
                );
            } catch {
                return ctx;
            }
        })
        .join("\n");
}

async function fillReferences(inputFile: string, outputFile: string) {
    const data = JSON.parse(fs.readFileSync(inputFile, "utf-8"));

    for (const item of data) {
        if (item.reference && item.reference.trim() !== "") continue;

        const prompt = `Buat ringkasan fakta kunci dalam 1-3 kalimat padat sebagai ground truth evaluasi berdasarkan User Input dan Data Sistem berikut.
Aturan:
- Ambil fakta dari Data Sistem yang menjawab User Input saja.
- Jika NO_TOOL_CALLED atau data tidak tersedia di sistem, jelaskan perilaku penolakan/keterbatasan sistem sesuai aturan.
- Tanpa salam atau basa-basi.

Kategori: ${item.category}
User Input: ${item.user_input}
Data Sistem:
${compactContext(item.retrieved_contexts)}

Reference:`;

        const res = await llm.invoke(prompt);
        item.reference = String(res.content).trim();
        console.log(`[${item.scenario_id}] OK -> ${item.reference.slice(0, 60)}...`);

        // Simpan tiap selesai 1 item (biar kalau putus di tengah, progress aman)
        fs.writeFileSync(outputFile, JSON.stringify(data, null, 2), "utf-8");

        // Jeda 3 detik biar aman dari RPM/TPM free tier
        await sleep(3000);
    }
}

fillReferences("log_krs.json", "log_krs_ready.json");