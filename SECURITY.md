# Security

Please do not open a public issue for a security problem.

Report it through [GitHub private vulnerability reporting](https://github.com/itsrahulap/koin/security/advisories/new). Include the steps to reproduce and the version you used. Fixes go into the latest release only.

Koin keeps its data on the device in an unencrypted SQLite database, and exported backups are plain files. Anyone who can read a backup file can read your entries.
