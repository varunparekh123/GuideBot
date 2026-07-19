## Current Status

GuideBot is currently at a working prototype stage. It can capture the screen, send the screenshot and user goal to an AI model, receive a structured next-step response, draw an overlay around the target UI element, listen for the user's click, and continue until the AI marks the goal complete.

### Working Features

- Floating macOS assistant window
- ScreenCaptureKit screenshot capture
- OpenAI vision-based UI interpretation
- Structured JSON guidance responses
- Overlay target highlighting
- Human-in-the-loop click verification
- Completion detection
- Semantic target metadata using `targetLabel` and `targetRole`

### Known Limitations

The current version relies mostly on screenshot-based reasoning. This works for simple visible targets, but it can struggle with exact UI state detection, repeated targets, and complex app interfaces.

### Next Planned Milestone

Build an `AccessibilityInspector` using the macOS Accessibility API. This will allow GuideBot to read visible UI elements, labels, roles, states, and frames directly from the operating system, making target detection more reliable and less dependent on screenshot coordinate guessing.