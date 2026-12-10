# Git Commit Guidelines

Panduan standar penulisan Git Commit untuk menjaga konsistensi, keterbacaan, dan kemudahan pemeliharaan riwayat perubahan source code.

## 1. Commit Message Convention

Gunakan format **Conventional Commits** untuk setiap Commit.

### Format

```text
<type>(<scope>): <description>
```

Keterangan:

- `type`: Jenis perubahan yang dilakukan.
- `scope`: Bagian aplikasi atau modul yang mengalami perubahan (opsional).
- `description`: Ringkasan perubahan secara singkat dan jelas.

### 1.1 Commit Types

| Type | Keterangan | Penggunaan |
|---|---|---|
| `feat` | Feature | Menambahkan fitur baru. |
| `fix` | Fix | Memperbaiki bug atau kesalahan fungsi. |
| `refactor` | Refactoring | Merapikan atau menyusun ulang kode tanpa mengubah perilaku aplikasi. |
| `perf` | Performance | Meningkatkan performa aplikasi. |
| `docs` | Documentation | Menambahkan atau memperbarui dokumentasi. |
| `style` | Code Style | Perubahan format kode tanpa mengubah logika. |
| `test` | Testing | Menambahkan atau memperbaiki pengujian. |
| `build` | Build | Mengubah konfigurasi build atau dependensi. |
| `ci` | Continuous Integration | Mengubah konfigurasi CI/CD. |
| `chore` | Maintenance | Pekerjaan pemeliharaan atau pendukung lainnya. |

### 1.2 Scope

Scope digunakan untuk menunjukkan bagian aplikasi yang mengalami perubahan.

Contoh:

- `auth`: Autentikasi dan login.
- `dashboard`: Halaman dashboard.
- `notification`: Notifikasi.
- `profile`: Profil pengguna.
- `oss`: Modul validasi OSS.
- `api`: Integrasi API.
- `database`: Pengelolaan database.
- `ui`: Tampilan antarmuka.

Scope dapat disesuaikan dengan struktur dan modul masing-masing proyek.

### 1.3 Commit Message Examples

**Menambahkan fitur:**

```text
feat(dashboard): add industry statistics
feat(oss): implement OCR document scanning
feat(profile): add profile editing feature
```

**Memperbaiki bug:**

```text
fix(auth): handle expired authentication token
fix(notification): correct notification icon
fix(dashboard): handle empty API response
```

**Merapikan kode:**

```text
refactor(dashboard): reorganize dashboard structure
refactor(api): simplify API response handling
refactor(oss): separate validation logic
```

**Meningkatkan performa:**

```text
perf(dashboard): optimize data loading
perf(api): reduce unnecessary API requests
```

**Memperbarui dokumentasi:**

```text
docs(readme): update installation instructions
docs(api): document authentication endpoints
```

### 1.4 Writing Rules

Ketentuan penulisan Commit Message:

1. Gunakan bahasa Inggris secara konsisten.
2. Gunakan huruf kecil pada `type`, `scope`, dan description.
3. Gunakan bentuk kalimat perintah atau imperative mood.
4. Hindari penggunaan tanda titik di akhir description.
5. Gunakan judul yang singkat, spesifik, dan mudah dipahami.
6. Hindari judul yang terlalu umum seperti `update`, `fix bug`, atau `changes`.
7. Gunakan scope jika membantu menjelaskan bagian aplikasi yang diubah.

---

## 2. Commit Title and Description

Setiap Commit dapat memiliki dua bagian utama:

- **Summary:** Judul singkat yang menjelaskan perubahan utama.
- **Description:** Penjelasan lebih detail mengenai perubahan yang dilakukan.

### 2.1 Summary (Commit Title)

Summary merupakan judul utama Commit dan harus mengikuti format Conventional Commits.

Contoh:

```text
feat(dashboard): integrate live database
```

Judul harus dapat menjelaskan inti perubahan tanpa harus membaca keseluruhan Description.

### 2.2 Description (Commit Description)

Description digunakan untuk memberikan informasi tambahan mengenai perubahan yang dilakukan.

Gunakan format bullet points agar mudah dibaca.

Contoh:

```text
- Connect dashboard industry data to the live database.
- Update API integration to use production endpoints.
- Organize dashboard files to improve maintainability.
```

Description sebaiknya menjelaskan:

- Perubahan apa saja yang dilakukan.
- Bagian atau komponen yang terdampak.
- Tujuan perubahan jika tidak langsung terlihat dari judul.

### 2.3 Commit Examples

**A. Menambahkan fitur dashboard**

Summary:

```text
feat(dashboard): integrate live database
```

Description:

```text
- Connect dashboard industry data to the live database.
- Update data retrieval to use production API.
- Organize dashboard files for easier maintenance.
```

**B. Memperbaiki notifikasi**

Summary:

```text
fix(notification): improve notification icon
```

Description:

```text
- Fix notification icon display.
- Add Garuda image to notification icon.
- Update notification title and description.
```

**C. Merapikan struktur kode**

Summary:

```text
refactor(dashboard): reorganize dashboard files
```

Description:

```text
- Separate dashboard components into dedicated files.
- Improve source code organization.
- Simplify future maintenance.
```

**D. Memperbaiki validasi OSS**

Summary:

```text
fix(oss): improve business data validation
```

Description:

```text
- Fix KBLI validation handling.
- Improve handling of incomplete business data.
- Update validation error messages.
```

---

## 3. Atomic Commit Principle

Terapkan prinsip **Atomic Commit**, yaitu satu Commit mewakili satu kelompok perubahan yang saling berkaitan dan memiliki tujuan yang jelas.

Contoh pengembangan dashboard:

| Aktivitas | Commit |
|---|---|
| Membuat model dashboard | `feat(dashboard): add dashboard data model` |
| Membuat API service | `feat(dashboard): implement dashboard API service` |
| Menghubungkan halaman dashboard | `feat(dashboard): connect dashboard to API` |
| Memperbaiki loading | `fix(dashboard): handle dashboard loading state` |
| Merapikan komponen | `refactor(dashboard): organize dashboard components` |

Hindari menggabungkan perubahan yang tidak berkaitan dalam satu Commit.

Namun, perubahan kecil yang merupakan bagian dari satu tujuan pekerjaan boleh digabungkan.

---

## 4. Commit Description Guidelines

Gunakan ketentuan berikut ketika menulis Description:

1. Gunakan bullet points.
2. Satu bullet menjelaskan satu perubahan.
3. Hindari mengulang informasi yang sudah dijelaskan dalam Summary.
4. Jelaskan dampak perubahan jika diperlukan.
5. Tidak perlu mengisi Description jika perubahan sangat sederhana dan judul sudah cukup menjelaskan.

### Good Example

```text
Summary:
feat(auth): add biometric authentication

Description:
- Implement fingerprint authentication.
- Add biometric availability checking.
- Handle authentication failure scenarios.
```

### Bad Example

```text
Summary:
update login

Description:
- Update login.
- Fix some things.
- Improve application.
```

---

## 5. General Guidelines

| Aspek | Standar |
|---|---|
| Commit title | Conventional Commits |
| Commit language | English |
| Description | Bullet points |
| Title capitalization | Lowercase |
| Title ending | Without period |
| Scope | Optional, recommended |
| Commit structure | Atomic Commit |
| Description length | Concise and informative |

## 6. Quick Reference

Gunakan pola berikut sebagai referensi ketika membuat Commit:

```text
feat(scope): add new functionality
fix(scope): fix specific issue
refactor(scope): improve code structure
perf(scope): optimize performance
docs(scope): update documentation
style(scope): improve code formatting
test(scope): add unit tests
build(scope): update build configuration
ci(scope): update CI configuration
chore(scope): perform maintenance
```

---

**Objective**

Menerapkan standar Git Commit yang konsisten agar riwayat perubahan source code mudah dibaca, ditelusuri, dipahami, dan dipelihara oleh developer, baik dalam pengembangan individu maupun kolaborasi tim.