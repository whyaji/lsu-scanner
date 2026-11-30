# Changelog

## Unreleased

### Added

- Arsip Gudang NT, Keluar Gudang NT and Kirim Lab External activities with photo (database version 8).
- Second sertifikat PDF in Kirim Sertifikat when sample D also went to the lab.
- Per-sample status on the sample detail screen; Kirim Lab is limited to samples A and D.
- Pupuk Lab role support and offline-first Terima Lab receipt flow.
- SmartLab master-data cache for fertilizer lab forms.
- Reusable dialog, banner, toast, form, layout, and journey-track widgets.
- Versioned SQLite migrations and domain-specific DAOs.
- Domain-specific API classes and strategy-based upload processing.

### Changed

- Terima Lab captures QR and typed sample codes offline without SmartLab master data; SmartLab drafts are completed in SmartLab.
- Fertilizer lab receipts now forward through SampleTrack to SmartLab.
- Feedback uses dialogs, banners, and toasts instead of SnackBar.
- Login and fertilizer home screens use the shared design-system widgets.
- Theme tokens support accessible light and dark semantic colors.
- Updated Flutter dependencies and Android build configuration for the SDK upgrade.

### Fixed

- Fertilizer scans identify pending local duplicates and explain how to remove them before rescanning.
- Fertilizer history deletion is visible on activity details and is available for uploaded lab receipts.
- Pupuk Lab-only users no longer require regional selection.
- Local receipt retries distinguish permanent validation failures from retryable network failures.
- Deprecated Flutter color and form-field APIs were removed.
- Restored Flutter Material imports and updated certificate file selection and Firebase registration for the new package APIs.
- QR scanners wait for the camera to stop before navigating and coordinate camera access when scanning again.
- Closing a QR scan error exits the scanner; retrying resumes scanning. Camera operation failures show a retry action.
