# Spesifikasi Standar Pengujian & Logging Evaluasi AI Agent (RAGAS)

Dokumen ini merupakan kontrak standar wajib bagi seluruh tim (**Agent Keuangan Firefly III**, **Agent Subtitle YouTube**, dan **Agent KRS Akademik**) agar hasil pengujian dari berbagai bahasa pemrograman (Python & TypeScript) serta arsitektur (LangChain/LangGraph & Custom Service) menghasilkan format data yang **100% identik** untuk dievaluasi menggunakan `ragas`.

---

## 1. Aturan Umum Pengujian

1. **Jumlah Skenario:** Setiap agen wajib diuji dengan **15 skenario perintah (_prompt_)** yang terdiri dari:
   - `STD-01` s.d. `STD-05`: **Operasi Standar / Baca Data** (5 skenario)
   - `FLT-01` s.d. `FLT-05`: **Operasi Spesifik / Filter Parameter** (5 skenario)
   - `EDG-01` s.d. `EDG-05`: **Penanganan Error / Edge Case** (5 skenario)
2. **Output Wajib per Kelompok:** Masing-masing kelompok mengumpulkan **1 file JSON** berisi array dari 15 objek hasil uji:
   - `log_keuangan.json`
   - `log_youtube.json`
   - `log_krs.json`

---

## 2. Kontrak Skema JSON (Wajib Identik)

Setiap item di dalam array JSON wajib mengikuti struktur dan tipe data berikut tanpa mengubah nama _key_:

```json
[
  {
    "scenario_id": "STD-01",
    "category": "Standar",
    "user_input": "Cek saldo semua rekening saya saat ini",
    "retrieved_contexts": ["TOOL_CALL: get_accounts({})", "API_RESPONSE: {\"BCA\": 8350000, \"SeaBank\": 100000}"],
    "response": "Saldo Anda saat ini: BCA Rp8.350.000 dan SeaBank Rp100.000.",
    "reference": "Saldo BCA Rp8.350.000 dan SeaBank Rp100.000.",
    "human_eval": {
      "correctness": 5,
      "helpfulness": 5,
      "grounding": 5,
      "completeness": 5
    }
  }
]
```

### Penjelasan Field:

- **`scenario_id`** _(string)_: Kode skenario (`STD-01`..`STD-05`, `FLT-01`..`FLT-05`, `EDG-01`..`EDG-05`).
- **`category`** _(string)_: Isi salah satu dari `"Standar"`, `"Filter"`, atau `"EdgeCase"`.
- **`user_input`** _(string)_: Teks _prompt_ asli yang dikirimkan penguji ke agen.
- **`retrieved_contexts`** _(array of strings)_: Daftar konteks yang diambil sistem sebelum menjawab. Wajib berisi pasangan string dengan prefix baku:
  - `"TOOL_CALL: nama_fungsi({argumen_json})"`
  - `"API_RESPONSE: {hasil_mentah_api_atau_transkrip}"`
  - _Catatan Edge Case:_ Jika agen tidak memanggil _tool_ sama sekali (misal menolak akses sebelum _login_), isi dengan `["NO_TOOL_CALLED"]`.
- **`response`** _(string)_: Teks jawaban akhir yang ditampilkan agen ke pengguna.
- **`reference`** _(string)_: Kunci jawaban faktual (_ground truth_) sesuai kondisi asli database/video. Diisi manual oleh penguji setelah pengujian selesai.
- **`human_eval`** _(object)_: Penilaian manual penguji menggunakan skala Likert **1 sampai 5** (`1` = Sangat Buruk, `2` = Buruk, `3` = Cukup, `4` = Baik, `5` = Sangat Baik) pada 4 indikator: `correctness`, `helpfulness`, `grounding`, `completeness`.

---

## 3. Implementasi Logger Berdasarkan Stack Tiap Kelompok

Pilih salah satu implementasi berikut sesuai _tech stack_ masing-masing agar file JSON langsung ter-generate otomatis setiap kali _prompt_ dijalankan:

### A. Untuk Stack LangChain / LangGraph (Python)

Gunakan helper ini untuk mengekstrak `AIMessage.tool_calls` dan `ToolMessage` langsung dari `result["messages"]`:

```python
import json
import os
from langchain_core.messages import AIMessage, ToolMessage

def append_eval_log(
    file_path: str,
    scenario_id: str,
    category: str,
    user_input: str,
    messages: list,
    final_response: str,
    reference: str = ""
):
    retrieved_contexts = []

    for msg in messages:
        if isinstance(msg, AIMessage) and getattr(msg, "tool_calls", None):
            for tc in msg.tool_calls:
                retrieved_contexts.append(
                    f"TOOL_CALL: {tc['name']}({json.dumps(tc['args'], ensure_ascii=False)})"
                )
        elif isinstance(msg, ToolMessage):
            retrieved_contexts.append(f"API_RESPONSE: {msg.content}")

    if not retrieved_contexts:
        retrieved_contexts = ["NO_TOOL_CALLED"]

    entry = {
        "scenario_id": scenario_id,
        "category": category,
        "user_input": user_input,
        "retrieved_contexts": retrieved_contexts,
        "response": final_response,
        "reference": reference,
        "human_eval": {
            "correctness": 5,
            "helpfulness": 5,
            "grounding": 5,
            "completeness": 5
        }
    }

    data = []
    if os.path.exists(file_path):
        with open(file_path, "r", encoding="utf-8") as f:
            data = json.load(f)

    data.append(entry)
    with open(file_path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
```

---

### B. Untuk Stack LangChain / LangGraph (TypeScript)

Gunakan helper ini di _route handler_ backend sebelum mengembalikan respons ke _client_:

```typescript
import fs from "fs";
import path from "path";

interface EvalLogEntry {
  scenario_id: string;
  category: "Standar" | "Filter" | "EdgeCase";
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

export function appendEvalLogTS(
  fileName: string,
  params: {
    scenarioId: string;
    category: "Standar" | "Filter" | "EdgeCase";
    userInput: string;
    messages: any[]; // Array messages dari output graph.invoke() LangChain TS
    finalResponse: string;
    reference?: string;
  },
) {
  const filePath = path.join(process.cwd(), fileName);
  const retrievedContexts: string[] = [];

  for (const msg of params.messages) {
    // Cek AIMessage yang memanggil tool
    if (msg.tool_calls && Array.isArray(msg.tool_calls)) {
      for (const tc of msg.tool_calls) {
        retrievedContexts.push(`TOOL_CALL: ${tc.name}(${JSON.stringify(tc.args ?? {})})`);
      }
    }
    // Cek ToolMessage hasil eksekusi API
    if (msg._getType?.() === "tool" || msg.role === "tool") {
      const content = typeof msg.content === "string" ? msg.content : JSON.stringify(msg.content);
      retrievedContexts.push(`API_RESPONSE: ${content}`);
    }
  }

  if (retrievedContexts.length === 0) {
    retrievedContexts.push("NO_TOOL_CALLED");
  }

  const entry: EvalLogEntry = {
    scenario_id: params.scenarioId,
    category: params.category,
    user_input: params.userInput,
    retrieved_contexts: retrievedContexts,
    response: params.finalResponse,
    reference: params.reference ?? "",
    human_eval: {
      correctness: 5,
      helpfulness: 5,
      grounding: 5,
      completeness: 5,
    },
  };

  let existing: EvalLogEntry[] = [];
  if (fs.existsSync(filePath)) {
    existing = JSON.parse(fs.readFileSync(filePath, "utf-8"));
  }

  existing.push(entry);
  fs.writeFileSync(filePath, JSON.stringify(existing, null, 2), "utf-8");
}
```

---

### C. Untuk Stack Custom Service / Non-LangChain (Python)

Untuk agen yang memanggil fungsi/API secara langsung tanpa orkestrator LangChain (misalnya pemanggilan fungsi `radar_tool` / `qa_service`), tangkap nama fungsi, parameter dict, dan hasil kembaliannya ke dalam list `tool_traces` lalu simpan dengan fungsi berikut:

```python
import json
import os

def append_custom_eval_log(
    file_path: str,
    scenario_id: str,
    category: str,
    user_input: str,
    tool_traces: list[dict],  # Format: [{"name": "search_videos", "args": {...}, "output": "..."}]
    final_response: str,
    reference: str = ""
):
    retrieved_contexts = []

    for trace in tool_traces:
        args_str = json.dumps(trace.get("args", {}), ensure_ascii=False)
        out_raw = trace.get("output", "")
        out_str = out_raw if isinstance(out_raw, str) else json.dumps(out_raw, ensure_ascii=False)

        retrieved_contexts.append(f"TOOL_CALL: {trace['name']}({args_str})")
        retrieved_contexts.append(f"API_RESPONSE: {out_str}")

    if not retrieved_contexts:
        retrieved_contexts = ["NO_TOOL_CALLED"]

    entry = {
        "scenario_id": scenario_id,
        "category": category,
        "user_input": user_input,
        "retrieved_contexts": retrieved_contexts,
        "response": final_response,
        "reference": reference,
        "human_eval": {
            "correctness": 5,
            "helpfulness": 5,
            "grounding": 5,
            "completeness": 5
        }
    }

    data = []
    if os.path.exists(file_path):
        with open(file_path, "r", encoding="utf-8") as f:
            data = json.load(f)

    data.append(entry)
    with open(file_path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
```

---

## 4. Script Evaluator Terpusat (`evaluate_all.py`)

Setelah ketiga file JSON (`log_keuangan.json`, `log_youtube.json`, `log_krs.json`) terkumpul dan field `reference` serta `human_eval` sudah diverifikasi, jalankan satu skrip Python ini untuk menghasilkan seluruh skor tabel Bab 3:

```bash
pip install ragas langchain-google-genai
```

```python
import json
import os
from ragas import EvaluationDataset, SingleTurnSample, evaluate
from ragas.metrics import (
    Faithfulness,
    ResponseRelevancy,
    LLMContextPrecisionWithReference,
    FactualCorrectness,
)
from ragas.llms import LangchainLLMWrapper
from ragas.embeddings import LangchainEmbeddingsWrapper
from langchain_google_genai import ChatGoogleGenerativeAI, GoogleGenerativeAIEmbeddings

os.environ["GOOGLE_API_KEY"] = "ISI_API_KEY_GEMINI_KAMU"

evaluator_llm = LangchainLLMWrapper(
    ChatGoogleGenerativeAI(model="gemini-2.5-flash", temperature=0)
)
evaluator_embeddings = LangchainEmbeddingsWrapper(
    GoogleGenerativeAIEmbeddings(model="models/text-embedding-004")
)

metrics = [
    LLMContextPrecisionWithReference(llm=evaluator_llm),
    Faithfulness(llm=evaluator_llm),
    ResponseRelevancy(llm=evaluator_llm, embeddings=evaluator_embeddings),
    FactualCorrectness(llm=evaluator_llm),
]

def run_evaluation(json_path: str, agent_label: str):
    with open(json_path, "r", encoding="utf-8") as f:
        raw_data = json.load(f)

    samples = []
    h_totals = {"correctness": 0, "helpfulness": 0, "grounding": 0, "completeness": 0}

    for item in raw_data:
        samples.append(
            SingleTurnSample(
                user_input=item["user_input"],
                retrieved_contexts=item["retrieved_contexts"],
                response=item["response"],
                reference=item["reference"],
            )
        )
        for k in h_totals:
            h_totals[k] += item["human_eval"][k]

    dataset = EvaluationDataset(samples=samples)
    ragas_result = evaluate(dataset=dataset, metrics=metrics)
    df = ragas_result.to_pandas()

    n = len(raw_data)
    he_detail = {k: round(v / n, 2) for k, v in h_totals.items()}
    he_mean_5 = round(sum(he_detail.values()) / 4, 2)
    he_norm = round((he_mean_5 - 1) / 4, 4)

    print(f"\n=== HASIL EVALUASI: {agent_label} (N={n}) ===")
    print("Context Precision :", round(df["llm_context_precision_with_reference"].mean(), 4))
    print("Faithfulness      :", round(df["faithfulness"].mean(), 4))
    print("Answer Relevance  :", round(df["answer_relevancy"].mean(), 4))
    print("Answer Correctness:", round(df["factual_correctness"].mean(), 4))
    print("Human Eval (1-5)  :", he_detail, "| Mean:", he_mean_5, "| Norm (0-1):", he_norm)

if __name__ == "__main__":
    run_evaluation("log_keuangan.json", "Agent Keuangan (Firefly III)")
    run_evaluation("log_youtube.json", "Agent Subtitle YouTube")
    run_evaluation("log_krs.json", "Agent KRS Akademik")
```
