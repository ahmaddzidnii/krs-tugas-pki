# KRS Tugas PKI

Aplikasi web untuk pengelolaan Kartu Rencana Studi (KRS) mahasiswa. Aplikasi menyediakan dashboard mahasiswa, pengisian KRS berdasarkan kurikulum dan periode akademik aktif, validasi aturan KRS, serta asisten AI untuk membantu pengguna memahami informasi akademik.

## Fitur Utama

- Login dan autentikasi berbasis session cookie.
- Dashboard mahasiswa.
- Menampilkan informasi akademik: IPK, IPS sebelumnya, SKS kumulatif, jatah SKS, dan sisa SKS.
- Menampilkan kelas yang ditawarkan sesuai kurikulum mahasiswa.
- Memilih dan menghapus kelas KRS dengan validasi kuota, jadwal, prasyarat, dan batas SKS.
- Asisten AI berbasis Google Gemini dengan respons streaming.
- Riwayat percakapan agent disimpan per thread di database.
- Agent tamu dapat mengakses informasi umum; fitur terkait KRS mahasiswa memerlukan login.

## Teknologi

- Next.js 16 dan React 19
- TypeScript
- PostgreSQL
- Prisma 7 dengan `@prisma/adapter-pg`
- tRPC dan TanStack React Query
- LangChain dan Google Gemini
- Tailwind CSS 4
- Zustand

## Struktur Direktori

```text
prisma/                 Schema, konfigurasi data, dan seed database
src/app/                Halaman Next.js dan API route
src/agent/              Agent AI, tools, prompt, dan komponen chat
src/components/         Komponen UI yang digunakan bersama
src/contexts/           Context autentikasi dan validasi KRS
src/lib/                Utilitas, autentikasi, Prisma, dan aturan KRS
src/trpc/               Konfigurasi tRPC dan router backend
src/generated/prisma/   Prisma Client hasil generate
```

## Prasyarat

- Node.js dan npm
- PostgreSQL yang dapat diakses aplikasi
- API key Google Generative AI untuk fitur agent

## Menjalankan Secara Lokal

1. Instal dependensi:

   ```bash
   npm install
   ```

2. Buat file `.env` di root project:

   ```env
   DATABASE_URL="postgresql://USER:PASSWORD@HOST:5432/NAMA_DATABASE"
   GOOGLE_GENAI_API_KEY="your-google-genai-api-key"
   ```

3. Siapkan schema dan Prisma Client:

   ```bash
   npx prisma generate
   npx prisma migrate dev
   ```

4. Isi database dengan data awal:

   ```bash
   npx tsx prisma/seed.ts
   ```

5. Jalankan server development:

   ```bash
   npm run dev
   ```

   Buka `http://localhost:3000` di browser. Halaman root akan mengarahkan pengguna ke dashboard atau halaman login sesuai status autentikasi.

## Perintah NPM

| Perintah | Kegunaan |
| --- | --- |
| `npm run dev` | Menjalankan server development |
| `npm run build` | Membuat build production |
| `npm run start` | Menjalankan build production |
| `npm run lint` | Menjalankan ESLint |

## Alur Utama

### KRS

Halaman pengisian KRS menggunakan router tRPC pada `src/trpc/routers/krs.ts`. Data yang ditampilkan dibatasi oleh mahasiswa yang sedang login, kurikulum mahasiswa, dan periode akademik aktif. Akses prosedur KRS juga memeriksa status akses melalui aturan pada `src/lib/krs-rule.ts`.

### Agent AI

- `POST /api/agent/init` membuat atau mengambil thread agent dan menyimpan ID-nya di cookie `agent_thread_id`.
- `POST /api/agent` menerima body JSON `{ "message": "..." }`.
- Respons dikirim sebagai Server-Sent Events (SSE).
- Riwayat pesan disimpan pada model `Thread` dan `Message`.
- Agent menggunakan `ragTool` untuk informasi umum dan `krsTool` untuk operasi/informasi KRS pengguna yang sudah login.

## Database

Model utama pada `prisma/schema.prisma` meliputi:

- `User`, `Role`, `Session`
- `Mahasiswa` dan `Dosen`
- `Fakultas`, `ProgramStudi`, `Kurikulum`, `DetailKurikulum`
- `MataKuliah`, `KelasDitawarkan`, `JadwalKelas`
- `PeriodeAkademik`, `Krs`, `DetailKrs`
- `Thread` dan `Message` untuk riwayat agent

Setiap perubahan schema perlu diikuti dengan migration dan generate ulang Prisma Client:

```bash
npx prisma migrate dev --name nama-perubahan
npx prisma generate
```

## Catatan Pengembangan

- Jangan mengedit file di `src/generated/prisma` secara manual karena file tersebut dihasilkan oleh Prisma.
- Pastikan terdapat periode akademik aktif dan data mahasiswa yang sesuai sebelum menguji alur KRS.
- Fitur agent memerlukan `GOOGLE_GENAI_API_KEY`; tanpa key tersebut endpoint agent tidak dapat menghasilkan jawaban.
