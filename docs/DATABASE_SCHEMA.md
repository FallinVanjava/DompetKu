# Database Schema — DompetKu

Versi schema awal: `1`

Database berada di direktori privat aplikasi dan dienkripsi menggunakan Drift + SQLite3MultipleCiphers. Semua foreign key wajib aktif. Semua nominal Rupiah menggunakan integer 64-bit; jangan gunakan REAL/Double.

## 1. Entity Relationship Diagram

```mermaid
erDiagram
  WALLET ||--o{ TRANSACTION : records
  CATEGORY ||--o{ TRANSACTION : classifies
  CATEGORY ||--o{ BUDGET : limits
  SAVINGS_GOAL ||--o{ SAVINGS_TRANSACTION : contains

  WALLET {
    TEXT id PK
    TEXT name
    INTEGER opening_balance
    TEXT currency_code
    TEXT created_at_utc
    TEXT updated_at_utc
  }
  CATEGORY {
    TEXT id PK
    TEXT name
    TEXT kind
    TEXT icon_key
    INTEGER is_default
    INTEGER is_archived
    INTEGER sort_order
    TEXT created_at_utc
    TEXT updated_at_utc
  }
  TRANSACTION {
    TEXT id PK
    TEXT wallet_id FK
    TEXT category_id FK
    TEXT type
    INTEGER amount
    TEXT transaction_date
    TEXT note
    TEXT created_at_utc
    TEXT updated_at_utc
  }
  SAVINGS_GOAL {
    TEXT id PK
    TEXT name
    INTEGER target_amount
    TEXT target_date
    TEXT description
    TEXT status
    TEXT created_at_utc
    TEXT updated_at_utc
  }
  SAVINGS_TRANSACTION {
    TEXT id PK
    TEXT goal_id FK
    TEXT type
    INTEGER amount
    TEXT transaction_date
    TEXT note
    TEXT created_at_utc
  }
  BUDGET {
    TEXT id PK
    TEXT category_id FK
    INTEGER year
    INTEGER month
    INTEGER limit_amount
    TEXT created_at_utc
    TEXT updated_at_utc
  }
```

## 2. Tabel

### 2.1 `wallet`

Satu baris saja untuk MVP. `id` dapat bernilai konstan `main`.

| Kolom | Tipe | Constraint | Arti |
|---|---|---|---|
| id | TEXT | PK | `main` |
| name | TEXT | NOT NULL | Nama dompet, default `Dompet Utama` |
| opening_balance | INTEGER | NOT NULL, >= 0 | Saldo ketika onboarding |
| currency_code | TEXT | NOT NULL, default `IDR` | MVP hanya IDR |
| created_at_utc | TEXT | NOT NULL | ISO-8601 UTC |
| updated_at_utc | TEXT | NOT NULL | ISO-8601 UTC |

Jangan update saldo berjalan ke kolom opening balance. Jika pengguna perlu koreksi saldo, buat record `ADJUSTMENT_IN` atau `ADJUSTMENT_OUT` pada `transaction`.

### 2.2 `category`

| Kolom | Tipe | Constraint |
|---|---|---|
| id | TEXT | PK |
| name | TEXT | NOT NULL |
| kind | TEXT | `INCOME` atau `EXPENSE` |
| icon_key | TEXT | NOT NULL |
| is_default | INTEGER | 0/1 |
| is_archived | INTEGER | 0/1 |
| sort_order | INTEGER | NOT NULL |
| created_at_utc | TEXT | NOT NULL |
| updated_at_utc | TEXT | NOT NULL |

Kategori yang telah dipakai tidak dihapus secara fisik; gunakan `is_archived=1`. Pastikan kategori yang dipilih pada form sesuai jenis transaksi.

### 2.3 `transaction`

| Kolom | Tipe | Constraint |
|---|---|---|
| id | TEXT | PK |
| wallet_id | TEXT | FK wallet(id), NOT NULL |
| category_id | TEXT | FK category(id), nullable hanya untuk adjustment |
| type | TEXT | `INCOME`, `EXPENSE`, `ADJUSTMENT_IN`, `ADJUSTMENT_OUT` |
| amount | INTEGER | NOT NULL, > 0 |
| transaction_date | TEXT | NOT NULL, `YYYY-MM-DD` |
| note | TEXT | nullable |
| created_at_utc | TEXT | NOT NULL |
| updated_at_utc | TEXT | NOT NULL |

Indeks:
- `(transaction_date DESC, created_at_utc DESC)`
- `(type, transaction_date)`
- `(category_id, transaction_date)`
- `(wallet_id, transaction_date)`

Aturan: `INCOME` hanya menggunakan kategori `INCOME`; `EXPENSE` hanya menggunakan kategori `EXPENSE`; adjustment tidak wajib kategori.

### 2.4 `savings_goal`

| Kolom | Tipe | Constraint |
|---|---|---|
| id | TEXT | PK |
| name | TEXT | NOT NULL |
| target_amount | INTEGER | NOT NULL, > 0 |
| target_date | TEXT | nullable, `YYYY-MM-DD` |
| description | TEXT | nullable |
| status | TEXT | `ACTIVE`, `COMPLETED`, `ARCHIVED` |
| created_at_utc | TEXT | NOT NULL |
| updated_at_utc | TEXT | NOT NULL |

Saldo target tidak disimpan di baris goal. Hitung dari tabel `savings_transaction` agar riwayat tetap menjadi sumber kebenaran.

### 2.5 `savings_transaction`

| Kolom | Tipe | Constraint |
|---|---|---|
| id | TEXT | PK |
| goal_id | TEXT | FK savings_goal(id), NOT NULL |
| type | TEXT | `DEPOSIT` atau `WITHDRAWAL` |
| amount | INTEGER | NOT NULL, > 0 |
| transaction_date | TEXT | NOT NULL, `YYYY-MM-DD` |
| note | TEXT | nullable |
| created_at_utc | TEXT | NOT NULL |

Indeks: `(goal_id, transaction_date DESC)`, `(transaction_date DESC)`.

### 2.6 `budget`

| Kolom | Tipe | Constraint |
|---|---|---|
| id | TEXT | PK |
| category_id | TEXT | FK category(id), NOT NULL |
| year | INTEGER | NOT NULL |
| month | INTEGER | 1–12 |
| limit_amount | INTEGER | NOT NULL, > 0 |
| created_at_utc | TEXT | NOT NULL |
| updated_at_utc | TEXT | NOT NULL |

Constraint unik: `(category_id, year, month)`. Hanya kategori EXPENSE yang dapat mempunyai budget.

### 2.7 `backup_state` (lokal)

Tabel/secure preferences untuk status backup. Nilai token atau secret tidak boleh disimpan di tabel ini.

| Kolom | Tipe | Arti |
|---|---|---|
| id | TEXT | PK, singleton `main` |
| enabled | INTEGER | 0/1 |
| provider | TEXT | `GOOGLE_DRIVE_APPDATA` |
| drive_file_id_latest | TEXT | nullable |
| drive_file_id_previous | TEXT | nullable |
| last_success_at_utc | TEXT | nullable |
| last_attempt_at_utc | TEXT | nullable |
| last_status | TEXT | status backup |
| last_error_code | TEXT | sanitized code |
| pending | INTEGER | 0/1 |
| format_version | INTEGER | versi format terakhir |

Password backup dan local DB key berada di secure storage, bukan di tabel ini.

## 3. Preferences Non-Rahasia

Gunakan SharedPreferences atau penyimpanan preferensi sederhana untuk nilai non-rahasia, misalnya:
- theme mode;
- auto-lock duration;
- hide balance;
- budget warning threshold;
- locale/date presentation;
- onboarding completion flag.

PIN verifier, salt PIN, backup password, database key, OAuth token tidak boleh disimpan di SharedPreferences biasa.

## 4. Rumus Query

```text
income_total = SUM(transaction.amount WHERE type = INCOME)
expense_total = SUM(transaction.amount WHERE type = EXPENSE)
adjustment_in = SUM(transaction.amount WHERE type = ADJUSTMENT_IN)
adjustment_out = SUM(transaction.amount WHERE type = ADJUSTMENT_OUT)
savings_deposit = SUM(savings_transaction.amount WHERE type = DEPOSIT)
savings_withdrawal = SUM(savings_transaction.amount WHERE type = WITHDRAWAL)

available_balance = opening_balance
                  + income_total
                  + adjustment_in
                  - expense_total
                  - adjustment_out
                  - savings_deposit
                  + savings_withdrawal

savings_balance = savings_deposit - savings_withdrawal
managed_total = available_balance + savings_balance

budget_used(category, year, month) = SUM(transaction.amount
  WHERE type = EXPENSE
  AND category_id = category
  AND transaction_date in selected month)
```

Query dashboard harus menghitung agregasi di SQLite, bukan memuat seluruh transaksi ke Dart.

## 5. Atomicity Rules

### Deposit

Dalam satu database transaction:
1. Hitung saldo tersedia terbaru.
2. Tolak jika saldo < nominal.
3. Insert `savings_transaction(DEPOSIT)`.
4. Commit.

### Withdrawal

Dalam satu database transaction:
1. Hitung saldo target terbaru.
2. Tolak jika saldo target < nominal.
3. Insert `savings_transaction(WITHDRAWAL)`.
4. Commit.

### Update/delete transaction

- Update/delete hanya pada record yang valid.
- Saldo dan budget diturunkan kembali dari ledger.
- Jangan update beberapa counter saldo terpisah tanpa satu transaction.

## 6. Backup Payload

Backup payload menyertakan `wallet`, `category`, `transaction`, `savings_goal`, `savings_transaction`, dan `budget`, ditambah metadata schema. Jangan sertakan local DB key, PIN verifier bila kebijakan produk tidak mengharuskannya, biometrik, OAuth token, atau nilai secure-storage. Pada restore, pengguna membuat PIN dan mengaktifkan ulang biometrik di instalasi baru.

## 7. Migrasi

- Gunakan Drift schema version.
- Setiap migration memiliki test dari database fixture versi sebelumnya.
- Backup format version terpisah dari Drift schema version.
- Restore lama harus melalui mapper/migration ke schema terbaru.
- Jangan mengubah cipher, algoritma, atau format key tanpa migration strategy dan test fixture.
