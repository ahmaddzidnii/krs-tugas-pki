import fs from "node:fs";
import path from "node:path";

const LOG_FILE = "log_krs.json";
// Menerima "(STD-01)" atau "[STD-01]"; FIL = FLT dan ERR = EDG
const SCENARIO_TAG = /^\s*[([](STD|FLT|FIL|EDG|ERR)-(0[1-5])[)\]]\s*/;
// Tag dipetakan ke ID dan kategori baku pada spesifikasi RAGAS
const SCENARIO_TYPES = {
  STD: { id: "STD", category: "Standar" },
  FLT: { id: "FLT", category: "Filter" },
  FIL: { id: "FLT", category: "Filter" },
  EDG: { id: "EDG", category: "EdgeCase" },
  ERR: { id: "EDG", category: "EdgeCase" },
} as const;

type Category = (typeof SCENARIO_TYPES)[keyof typeof SCENARIO_TYPES]["category"];

export interface EvalScenario {
  scenarioId: string;
  category: Category;
}

interface EvalLogEntry {
  scenario_id: string;
  category: Category;
  user_input: string;
  retrieved_contexts: string[];
  response: string;
  reference: string;
  human_eval: {
    correctness: number;
    helpfulness: number;
    grounding: number;
    completeness: number;
  };
}

// Memisahkan tag "(STD-01)" dari prompt. Tag diabaikan di production.
export function parseEvalScenario(raw: string): { message: string; scenario: EvalScenario | null } {
  const match = process.env.NODE_ENV === "production" ? null : raw.match(SCENARIO_TAG);
  const message = match ? raw.slice(match[0].length) : raw;

  if (!match || !message) return { message: raw, scenario: null };

  const { id, category } = SCENARIO_TYPES[match[1] as keyof typeof SCENARIO_TYPES];

  return {
    message,
    scenario: { scenarioId: `${id}-${match[2]}`, category },
  };
}

function stringify(value: unknown): string {
  if (typeof value === "string") return value;

  return JSON.stringify(value, (_key, item: unknown) => (typeof item === "bigint" ? item.toString() : item)) ?? String(value);
}

export function formatToolTrace(name: string, input: unknown, output: unknown): string[] {
  // streamEvents dapat membungkus argumen sebagai { input: "<json>" }
  const wrapped = (input as { input?: unknown } | null)?.input;
  const args = typeof wrapped === "string" ? wrapped : stringify(input ?? {});

  // Output tool berupa ToolMessage, ambil isinya saja
  const content = output && typeof output === "object" && "content" in output ? output.content : output;

  return [`TOOL_CALL: ${name}(${args})`, `API_RESPONSE: ${stringify(content)}`];
}

export function saveEvalLog(scenario: EvalScenario, userInput: string, contexts: string[], response: string): void {
  const filePath = path.join(process.cwd(), LOG_FILE);
  const entries: EvalLogEntry[] = fs.existsSync(filePath) ? JSON.parse(fs.readFileSync(filePath, "utf-8")) : [];
  const index = entries.findIndex((item) => item.scenario_id === scenario.scenarioId);

  const entry: EvalLogEntry = {
    scenario_id: scenario.scenarioId,
    category: scenario.category,
    user_input: userInput,
    retrieved_contexts: contexts.length > 0 ? contexts : ["NO_TOOL_CALLED"],
    response,
    reference: entries[index]?.reference ?? "",
    // Nilai default sesuai spesifikasi, wajib dinilai ulang secara manual
    human_eval: { correctness: 5, helpfulness: 5, grounding: 5, completeness: 5 },
  };

  if (index >= 0) entries[index] = entry;
  else entries.push(entry);

  fs.writeFileSync(filePath, JSON.stringify(entries, null, 2), "utf-8");
}
