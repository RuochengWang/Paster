# Changelog

## v1.1.1 (2026-11-16)

### Fixed
- Correct URL and multiline row heights after switching history categories.
- Use the system SwiftUI scroll container for history and settings, retaining thin overlay scrollbars.
- Lazily load application groups and reset the scroll position when changing categories or search filters.

## v1.1.0 (2026-11-16)

### Added
- All / URLs / By App categories and source-application groups.
- Application-name search with direct navigation to an app's records.
- Regression coverage for classification, storage, isolated clipboard handling, settings drafts, and native hotkeys.

### Changed
- New stacked-card application icon.
- Compact monochrome history panel with application headings and fine separators.
- Native Liquid Glass settings controls on supported systems, with compatible older-system appearances.
- One continuous settings scroll area with a thin overlay scrollbar.
- Settings and resets are committed with Done; Cancel leaves saved preferences unchanged.
- Global shortcuts use the native hotkey registration API and report registration conflicts.

### Fixed
- Preserve copied whitespace, indentation, and line endings.
- Prevent an app-initiated clipboard write from swallowing the next external copy.
- Copy successfully before closing the panel; missing images leave the existing clipboard untouched.
- Deduplicate images before saving and reject failed image writes.
- Clean up expired records without requiring a new copy and remove expired records when unpinned.
- Enforce history limits when loading existing records and preserve unreadable metadata in a recovery key.
- Accept the A key (virtual key code 0) and correct number-key labels.
- Refresh retention state and report login-item registration failures.
- Keep About and bundle versions in sync.

## v1.0.0 (2026-05-20)

- Initial release
- Clipboard monitoring for text and images
- Menu bar popover with history cards
- Search with real-time filtering
- Pin / unpin items
- Delete items (context menu)
- Retention settings (1 / 3 / 5 days)
- Privacy filter for password managers
- Launch at login support
- Image thumbnail display
- Source app tracking
