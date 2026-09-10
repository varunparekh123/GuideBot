# GuideBot

GuideBot is a human-in-the-loop macOS tutor that turns a natural-language goal into one clear on-screen action at a time. It combines OpenAI vision reasoning with the macOS Accessibility API, highlights the exact control to use, and waits for the user to click it before continuing.

## Highlights

- Captures the active display with ScreenCaptureKit
- Sends the goal and screenshot to the OpenAI Responses API
- Requests a single semantic target (`targetLabel` and `targetRole`)
- Resolves that target against the focused app's Accessibility tree
- Falls back to vision coordinates when an accessibility match is unavailable
- Draws a click-through overlay without taking focus from the active app
- Detects the user's click and advances one step at a time
- Stops repeated-target loops and caps sessions to protect API usage
- Keeps API keys outside source control

## Architecture

```text
User goal + clean screenshot
             |
             v
    OpenAI Responses API
  (semantic next action)
             |
             v
 macOS Accessibility matching ---- no match ----> vision coordinates
             |
             v
    click-through overlay
             |
             v
 user click -> verify -> next step
```

## Requirements

- macOS 14 or later
- Xcode 16 or later
- An OpenAI API key with access to a vision-capable model
- Screen Recording permission
- Accessibility permission for exact UI matching (the app can fall back to vision coordinates without it)

## Setup

1. Clone the repository and open `GuideBot.xcodeproj`.
2. In **Product > Scheme > Edit Scheme > Run > Arguments**, add `OPENAI_API_KEY` as an environment variable.
3. Optionally add `OPENAI_MODEL`. The default is `gpt-5.4-mini`.
4. Build and run the `GuideBot` scheme.
5. Approve Screen Recording when macOS asks. Click **Enable** in GuideBot to request Accessibility access.

The app uses the [OpenAI Responses API](https://developers.openai.com/api/reference/resources/responses/methods/create) with image input. Model availability and billing depend on your OpenAI account.

## How it works

`AIClient` asks the model for exactly one next click and a structured target. `AccessibilityInspector` walks the focused window's UI tree and scores visible, enabled controls against the model's label and role. `GuidanceSessionManager` chooses the accessibility frame when possible, otherwise uses the model's rectangle, and then waits for a matching global mouse click.

The model never performs the click. GuideBot is intentionally assistive: the user stays in control of every action.

## Privacy and security

- Screenshots are sent to the OpenAI API only when guidance is running.
- API responses are requested with `store: false`.
- The API key is read from the process environment and is never committed.
- Avoid using GuideBot on screens containing passwords, financial data, health information, or other sensitive content.
- Accessibility and Screen Recording permissions can be revoked in **System Settings > Privacy & Security**.

## Build from the command line

```bash
xcodebuild \
  -project GuideBot.xcodeproj \
  -scheme GuideBot \
  -configuration Debug \
  -derivedDataPath /tmp/GuideBotDerived \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## Current limitations

- Multi-display coordinate conversion is still optimized for the main display.
- Custom-drawn canvases and games often expose little Accessibility metadata.
- Completion detection is model-driven and may need a user-visible confirmation flow for higher-stakes tasks.
- GuideBot supports click guidance; text entry, dragging, scrolling, and keyboard shortcuts are future work.

## Roadmap

- Add unit tests for accessibility target scoring and coordinate conversion
- Pass a compact accessibility summary to the model for stronger state detection
- Support scrolling, typing, keyboard shortcuts, and drag targets
- Add local session history and explicit confirmation for sensitive actions
- Improve multi-display support and browser DOM integration

## License

MIT. See [LICENSE](LICENSE).
