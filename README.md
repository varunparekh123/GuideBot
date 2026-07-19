# GuideBot TODO

## Next Major Milestone: AccessibilityInspector

- Request/check macOS Accessibility permission
- Get frontmost app
- Get focused window
- Traverse visible accessibility elements
- Extract element title/label, role, frame, enabled state, selected state
- Print UI tree in debug mode
- Match AI `targetLabel` and `targetRole` to real accessibility elements
- Use accessibility frame for overlay when available
- Fall back to AI coordinates when no accessibility match exists

## Later

- Add browser/website support through DOM extraction or browser extension
- Improve overlay bubble placement
- Add session history to prevent repeated steps
- Add better error handling and retry logic
- Add app-specific teaching mode only when necessary, not as hardcoded rules