-- CreateEnum
CREATE TYPE "StatusMahasiswa" AS ENUM ('AKTIF', 'CUTI', 'DISPENSASI');

-- CreateEnum
CREATE TYPE "StatusPembayaran" AS ENUM ('LUNAS', 'BELUM_LUNAS');

-- CreateEnum
CREATE TYPE "JenjangStudi" AS ENUM ('S1', 'S2', 'S3');

-- CreateEnum
CREATE TYPE "JenisSemester" AS ENUM ('GANJIL', 'GENAP', 'PENDEK');

-- CreateEnum
CREATE TYPE "JenisMatkul" AS ENUM ('WAJIB', 'PILIHAN');

-- CreateEnum
CREATE TYPE "JenisDosen" AS ENUM ('DOSEN_TETAP_PNS', 'DOSEN_LUAR_BIASA', 'DOSEN_TETAP_BUKAN_PNS');

-- CreateEnum
CREATE TYPE "Hari" AS ENUM ('Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu');

-- CreateEnum
CREATE TYPE "MessageRole" AS ENUM ('USER', 'ASSISTANT');

-- CreateTable
CREATE TABLE "fakultas" (
    "id_fakultas" TEXT NOT NULL,
    "kode_fakultas" TEXT NOT NULL,
    "nama" TEXT NOT NULL,
    "singkatan" TEXT NOT NULL,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "fakultas_pkey" PRIMARY KEY ("id_fakultas")
);

-- CreateTable
CREATE TABLE "program_studi" (
    "id_prodi" TEXT NOT NULL,
    "id_fakultas" TEXT NOT NULL,
    "kode_prodi" TEXT NOT NULL,
    "nama" TEXT NOT NULL,
    "jenjang_studi" "JenjangStudi" NOT NULL,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "program_studi_pkey" PRIMARY KEY ("id_prodi")
);

-- CreateTable
CREATE TABLE "threads" (
    "id" TEXT NOT NULL,
    "userId" TEXT,
    "expiresAt" BIGINT,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "threads_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "messages" (
    "id" TEXT NOT NULL,
    "threadId" TEXT NOT NULL,
    "role" "MessageRole" NOT NULL,
    "content" TEXT NOT NULL,
    "created_at" BIGINT,

    CONSTRAINT "messages_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "users" (
    "id_user" TEXT NOT NULL,
    "id_role" TEXT NOT NULL,
    "username" TEXT NOT NULL,
    "password" TEXT NOT NULL,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id_user")
);

-- CreateTable
CREATE TABLE "sessions" (
    "id_session" TEXT NOT NULL,
    "id_user" TEXT NOT NULL,
    "expires_at" BIGINT NOT NULL,

    CONSTRAINT "sessions_pkey" PRIMARY KEY ("id_session")
);

-- CreateTable
CREATE TABLE "roles" (
    "id_role" TEXT NOT NULL,
    "nama_role" TEXT NOT NULL,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "roles_pkey" PRIMARY KEY ("id_role")
);

-- CreateTable
CREATE TABLE "mahasiswas" (
    "id_mahasiswa" TEXT NOT NULL,
    "id_prodi" TEXT NOT NULL,
    "id_user" TEXT NOT NULL,
    "id_dpa" TEXT NOT NULL,
    "id_kurikulum" TEXT NOT NULL,
    "nim" TEXT NOT NULL,
    "nama" TEXT NOT NULL,
    "ipk" DOUBLE PRECISION NOT NULL,
    "ips_lalu" DOUBLE PRECISION NOT NULL,
    "semester_berjalan" INTEGER NOT NULL,
    "sks_kumulatif" INTEGER NOT NULL,
    "jatah_sks" INTEGER NOT NULL,
    "status_mahasiswa" "StatusMahasiswa" NOT NULL,
    "status_pembayaran" "StatusPembayaran" NOT NULL,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "mahasiswas_pkey" PRIMARY KEY ("id_mahasiswa")
);

-- CreateTable
CREATE TABLE "Dosen" (
    "id_dosen" TEXT NOT NULL,
    "id_prodi" TEXT NOT NULL,
    "id_user" TEXT NOT NULL,
    "nip" TEXT NOT NULL,
    "nama" TEXT NOT NULL,
    "aktif_mengajar" BOOLEAN NOT NULL DEFAULT false,
    "jenis_dosen" "JenisDosen" NOT NULL,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "Dosen_pkey" PRIMARY KEY ("id_dosen")
);

-- CreateTable
CREATE TABLE "periode_akademik" (
    "id_periode" TEXT NOT NULL,
    "tahun_akademik" TEXT NOT NULL,
    "jenis_semester" "JenisSemester" NOT NULL,
    "tanggal_mulai_krs" DATE NOT NULL,
    "tanggal_selesai_krs" DATE NOT NULL,
    "waktu_buka_harian" VARCHAR(5) NOT NULL,
    "waktu_tutup_harian" VARCHAR(5) NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT false,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "periode_akademik_pkey" PRIMARY KEY ("id_periode")
);

-- CreateTable
CREATE TABLE "kurikulum" (
    "id_kurikulum" TEXT NOT NULL,
    "id_prodi" TEXT NOT NULL,
    "kode_kurikulum" TEXT NOT NULL,
    "nama" TEXT NOT NULL,
    "is_active" BOOLEAN NOT NULL DEFAULT false,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "kurikulum_pkey" PRIMARY KEY ("id_kurikulum")
);

-- CreateTable
CREATE TABLE "mata_kuliah" (
    "id_matkul" TEXT NOT NULL,
    "kode_matkul" TEXT NOT NULL,
    "nama" TEXT NOT NULL,
    "sks" INTEGER NOT NULL,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "mata_kuliah_pkey" PRIMARY KEY ("id_matkul")
);

-- CreateTable
CREATE TABLE "detail_kurikulum" (
    "id_detail_kurikulum" TEXT NOT NULL,
    "id_kurikulum" TEXT NOT NULL,
    "id_matkul" TEXT NOT NULL,
    "jenis_matkul" "JenisMatkul" NOT NULL DEFAULT 'WAJIB',
    "semester_paket" INTEGER NOT NULL,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "detail_kurikulum_pkey" PRIMARY KEY ("id_detail_kurikulum")
);

-- CreateTable
CREATE TABLE "jadwal_kelas" (
    "id_jadwal" TEXT NOT NULL,
    "id_kelas" TEXT NOT NULL,
    "hari" "Hari" NOT NULL,
    "waktu_mulai" INTEGER NOT NULL DEFAULT 0,
    "waktu_selesai" INTEGER NOT NULL DEFAULT 0,
    "ruang" TEXT NOT NULL,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "jadwal_kelas_pkey" PRIMARY KEY ("id_jadwal")
);

-- CreateTable
CREATE TABLE "kelas_ditawarkan" (
    "id_kelas" TEXT NOT NULL,
    "id_periode" TEXT NOT NULL,
    "id_matkul" TEXT NOT NULL,
    "nama_kelas" TEXT NOT NULL,
    "kuota" INTEGER NOT NULL,
    "terisi" INTEGER NOT NULL DEFAULT 0,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "kelas_ditawarkan_pkey" PRIMARY KEY ("id_kelas")
);

-- CreateTable
CREATE TABLE "dosen_pengajar_kelas" (
    "id_kelas" TEXT NOT NULL,
    "id_dosen" TEXT NOT NULL,

    CONSTRAINT "dosen_pengajar_kelas_pkey" PRIMARY KEY ("id_kelas","id_dosen")
);

-- CreateTable
CREATE TABLE "krs" (
    "id_krs" TEXT NOT NULL,
    "id_mahasiswa" TEXT NOT NULL,
    "id_periode" TEXT NOT NULL,
    "total_sks_diambil" INTEGER NOT NULL DEFAULT 0,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" BIGINT,
    "updated_at" BIGINT,

    CONSTRAINT "krs_pkey" PRIMARY KEY ("id_krs")
);

-- CreateTable
CREATE TABLE "detail_krs" (
    "id_krs" TEXT NOT NULL,
    "id_kelas" TEXT NOT NULL,

    CONSTRAINT "detail_krs_pkey" PRIMARY KEY ("id_krs","id_kelas")
);

-- CreateIndex
CREATE UNIQUE INDEX "fakultas_kode_fakultas_key" ON "fakultas"("kode_fakultas");

-- CreateIndex
CREATE UNIQUE INDEX "program_studi_kode_prodi_key" ON "program_studi"("kode_prodi");

-- CreateIndex
CREATE INDEX "messages_threadId_created_at_idx" ON "messages"("threadId", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "users_username_key" ON "users"("username");

-- CreateIndex
CREATE UNIQUE INDEX "roles_nama_role_key" ON "roles"("nama_role");

-- CreateIndex
CREATE UNIQUE INDEX "mahasiswas_id_user_key" ON "mahasiswas"("id_user");

-- CreateIndex
CREATE UNIQUE INDEX "mahasiswas_nim_key" ON "mahasiswas"("nim");

-- CreateIndex
CREATE UNIQUE INDEX "Dosen_id_user_key" ON "Dosen"("id_user");

-- CreateIndex
CREATE UNIQUE INDEX "Dosen_nip_key" ON "Dosen"("nip");

-- CreateIndex
CREATE UNIQUE INDEX "kurikulum_kode_kurikulum_key" ON "kurikulum"("kode_kurikulum");

-- CreateIndex
CREATE UNIQUE INDEX "mata_kuliah_kode_matkul_key" ON "mata_kuliah"("kode_matkul");

-- CreateIndex
CREATE UNIQUE INDEX "krs_id_mahasiswa_id_periode_key" ON "krs"("id_mahasiswa", "id_periode");

-- AddForeignKey
ALTER TABLE "program_studi" ADD CONSTRAINT "program_studi_id_fakultas_fkey" FOREIGN KEY ("id_fakultas") REFERENCES "fakultas"("id_fakultas") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "messages" ADD CONSTRAINT "messages_threadId_fkey" FOREIGN KEY ("threadId") REFERENCES "threads"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "users" ADD CONSTRAINT "users_id_role_fkey" FOREIGN KEY ("id_role") REFERENCES "roles"("id_role") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "sessions" ADD CONSTRAINT "sessions_id_user_fkey" FOREIGN KEY ("id_user") REFERENCES "users"("id_user") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "mahasiswas" ADD CONSTRAINT "mahasiswas_id_user_fkey" FOREIGN KEY ("id_user") REFERENCES "users"("id_user") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "mahasiswas" ADD CONSTRAINT "mahasiswas_id_kurikulum_fkey" FOREIGN KEY ("id_kurikulum") REFERENCES "kurikulum"("id_kurikulum") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Dosen" ADD CONSTRAINT "Dosen_id_user_fkey" FOREIGN KEY ("id_user") REFERENCES "users"("id_user") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "kurikulum" ADD CONSTRAINT "kurikulum_id_prodi_fkey" FOREIGN KEY ("id_prodi") REFERENCES "program_studi"("id_prodi") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "detail_kurikulum" ADD CONSTRAINT "detail_kurikulum_id_kurikulum_fkey" FOREIGN KEY ("id_kurikulum") REFERENCES "kurikulum"("id_kurikulum") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "detail_kurikulum" ADD CONSTRAINT "detail_kurikulum_id_matkul_fkey" FOREIGN KEY ("id_matkul") REFERENCES "mata_kuliah"("id_matkul") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "jadwal_kelas" ADD CONSTRAINT "jadwal_kelas_id_kelas_fkey" FOREIGN KEY ("id_kelas") REFERENCES "kelas_ditawarkan"("id_kelas") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "kelas_ditawarkan" ADD CONSTRAINT "kelas_ditawarkan_id_periode_fkey" FOREIGN KEY ("id_periode") REFERENCES "periode_akademik"("id_periode") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "kelas_ditawarkan" ADD CONSTRAINT "kelas_ditawarkan_id_matkul_fkey" FOREIGN KEY ("id_matkul") REFERENCES "mata_kuliah"("id_matkul") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "dosen_pengajar_kelas" ADD CONSTRAINT "dosen_pengajar_kelas_id_kelas_fkey" FOREIGN KEY ("id_kelas") REFERENCES "kelas_ditawarkan"("id_kelas") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "dosen_pengajar_kelas" ADD CONSTRAINT "dosen_pengajar_kelas_id_dosen_fkey" FOREIGN KEY ("id_dosen") REFERENCES "Dosen"("id_dosen") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "krs" ADD CONSTRAINT "krs_id_mahasiswa_fkey" FOREIGN KEY ("id_mahasiswa") REFERENCES "mahasiswas"("id_mahasiswa") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "krs" ADD CONSTRAINT "krs_id_periode_fkey" FOREIGN KEY ("id_periode") REFERENCES "periode_akademik"("id_periode") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "detail_krs" ADD CONSTRAINT "detail_krs_id_krs_fkey" FOREIGN KEY ("id_krs") REFERENCES "krs"("id_krs") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "detail_krs" ADD CONSTRAINT "detail_krs_id_kelas_fkey" FOREIGN KEY ("id_kelas") REFERENCES "kelas_ditawarkan"("id_kelas") ON DELETE CASCADE ON UPDATE CASCADE;
