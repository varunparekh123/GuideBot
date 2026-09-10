import Foundation
import AppKit

final class AIClient {
    var isConfigured: Bool {
        guard let key = ProcessInfo.processInfo.environment["OPENAI_API_KEY"] else {
            return false
        }
        return !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    enum AIClientError: Error, LocalizedError {
        case missingAPIKey
        case failedToCreateImageData
        case invalidURL
        case invalidResponse(String)
        case noOutputText
        case failedToParseJSON(String)

        var errorDescription: String? {
            switch self {
            case .missingAPIKey:
                return "Missing OPENAI_API_KEY. Add it in Xcode Scheme environment variables."
            case .failedToCreateImageData:
                return "Failed to convert screenshot to PNG data."
            case .invalidURL:
                return "Invalid OpenAI API URL."
            case .invalidResponse(let message):
                return "Invalid response from OpenAI: \(message)"
            case .noOutputText:
                return "No output text found in OpenAI response."
            case .failedToParseJSON(let raw):
                return "Failed to parse AI JSON. Raw output: \(raw)"
            }
        }
    }

    func resetMockSession() {
        // No-op now. Kept so existing GuidanceSessionManager code does not break.
    }

    func getNextStep(
        goal: String,
        screenshot: NSImage
    ) async throws -> GuideResponse {
        let apiKey = try getAPIKey()
        let base64Image = try convertImageToBase64PNG(screenshot)
        let prompt = buildPrompt(goal: goal, screenshot: screenshot)

        let requestBody = OpenAIRequest(
            model: ProcessInfo.processInfo.environment["OPENAI_MODEL"] ?? "gpt-5.4-mini",
            input: [
                OpenAIInputMessage(
                    role: "user",
                    content: [
                        OpenAIContentItem(
                            type: "input_text",
                            text: prompt,
                            image_url: nil
                        ),
                        OpenAIContentItem(
                            type: "input_image",
                            text: nil,
                            image_url: "data:image/png;base64,\(base64Image)"
                        )
                    ]
                )
            ],
            max_output_tokens: 500,
            store: false
        )

        let response = try await sendRequest(
            apiKey: apiKey,
            body: requestBody
        )

        let outputText = try extractOutputText(from: response)

        print("=== Raw AI Output ===")
        print(outputText)
        print("=====================")

        return try parseGuideResponse(from: outputText)
    }

    private func getAPIKey() throws -> String {
        guard let apiKey = ProcessInfo.processInfo.environment["OPENAI_API_KEY"],
              !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            throw AIClientError.missingAPIKey
        }

        return apiKey
    }

    private func convertImageToBase64PNG(_ image: NSImage) throws -> String {
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:])
        else {
            throw AIClientError.failedToCreateImageData
        }

        return pngData.base64EncodedString()
    }

    private func buildPrompt(goal: String, screenshot: NSImage) -> String {
        let width = Int(screenshot.size.width)
        let height = Int(screenshot.size.height)

        return """
        You are GuideBot, a desktop software tutor.

        The user wants to accomplish this goal:
        \(goal)

        You are looking at a screenshot of the user's Mac screen.

        Screenshot coordinate system:
        - Width: \(width)
        - Height: \(height)
        - Origin is TOP-LEFT.
        - x increases left to right.
        - y increases top to bottom.

        Your job:
        First decide whether the user's goal is already complete.
        If the goal is not complete, choose exactly one next UI element the user should click.
        Return the target as a rectangle in screenshot coordinates.

        Completion rules:
        - Before choosing a target, decide whether the user's goal is already complete.
        - If the goal is complete, return isComplete as true.
        - If isComplete is true, set instruction to "Done", explain what was completed, and set target x, y, width, and height to 0.
        - Do not ask the user to repeat an action that has already been completed.
        - For Finder folder creation: if a new folder exists, is being renamed, or a newly created folder is visible/selected, treat the task as complete.
        - For navigation goals like "open Downloads", the goal is complete only if the target location is currently selected/open in the main app window.
        - If Downloads is merely visible in the Finder sidebar but Recents or another folder is still selected, the goal is not complete. The next step should be to click Downloads.

        UI rules:
        - Do NOT complete the task yourself.
        - Do NOT give multiple steps.
        - Give only the next single click.
        - The rectangle should surround the UI element the user should click.
        - Prefer obvious clickable UI elements: buttons, menu items, tabs, fields, toolbar icons.
        - Avoid tiny menu bar items unless absolutely necessary.
        - Prefer large visible controls inside the active app window.
        - If choosing a macOS menu bar item like File, Edit, View, Go, Window, or Help, return a rectangle that fully surrounds the menu item's visible text with padding.
        - Do not return a rectangle between two menu items.
        - For small targets, use a rectangle at least 50 wide and 30 high.
        - The target rectangle should be easy for a human to click, not pixel-perfect tiny.
        - Avoid placing the target on top of the GuideBot window.
        - Prefer larger in-window controls over small menu bar targets when both are valid.

        Semantic target rules:
        - Always include targetLabel and targetRole when isComplete is false.
        - targetLabel should be the visible text/name of the UI element when available.
        - targetRole should describe the type of element, such as button, sidebar item, menu item, text field, toolbar icon, tab, or folder.
        
        App/window rules:
        - Ignore the GuideBot window, Xcode, the Dock, browser windows, and unrelated background apps unless the user's goal is about them.
        - If the app needed for the user's goal is not visible or not open, the next step should be to open or switch to that app.
        - If the app icon is visible in the Dock, highlight that Dock icon.
        - If the app is already open but behind another window, choose the visible window or Dock icon needed to bring it forward.
        - Do not assume the correct app is active just because its name appears in the menu bar; use the screenshot to decide what the user can actually click.
        - For Finder tasks, if no Finder window is visible, first choose the Finder icon in the Dock or another visible way to open Finder.
        - For Finder folder creation, if the user is in Recents and wants to create a folder, first guide them to choose a real folder location such as Desktop, Documents, Downloads, iCloud Drive, or the home folder.
        - Do not choose disabled or greyed-out UI elements as targets.
        - If the correct option is disabled, explain why and choose the next clickable step that would enable it.
        - Do not keep returning the same target repeatedly if the user appears to have already clicked it.
        - If the user clicked a menu item and the expected dropdown is not visible, choose a different path or explain the blocker.
        - Avoid top macOS menu bar items when there is a visible in-window alternative.
        - For Finder folder creation, prefer guiding the user to a real Finder location first, then use the most reliable visible control. If the folder already exists, return isComplete true.

        Return ONLY valid JSON.
        No markdown.
        No text outside JSON.
        

        JSON format:
        {
          "isComplete": false,
          "targetLabel": "Downloads",
          "targetRole": "Finder sidebar item",
          "instruction": "Click ...",
          "explanation": "This helps because ...",
          "target": {
            "x": 0,
            "y": 0,
            "width": 100,
            "height": 50
          }
        }
        """
    }

    private func sendRequest(
        apiKey: String,
        body: OpenAIRequest
    ) async throws -> OpenAIResponse {
        guard let url = URL(string: "https://api.openai.com/v1/responses") else {
            throw AIClientError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIClientError.invalidResponse("No HTTP response.")
        }

        if !(200...299).contains(httpResponse.statusCode) {
            let raw = String(data: data, encoding: .utf8) ?? "No error body"
            print("OpenAI error status:", httpResponse.statusCode)
            print("OpenAI error body:", raw)
            throw AIClientError.invalidResponse(raw)
        }

        return try JSONDecoder().decode(OpenAIResponse.self, from: data)
    }

    private func extractOutputText(from response: OpenAIResponse) throws -> String {
        for outputItem in response.output {
            if let content = outputItem.content {
                for contentItem in content {
                    if contentItem.type == "output_text",
                       let text = contentItem.text {
                        return text
                    }
                }
            }
        }

        throw AIClientError.noOutputText
    }

    private func parseGuideResponse(from outputText: String) throws -> GuideResponse {
        let cleaned = outputText
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let data = cleaned.data(using: .utf8) else {
            throw AIClientError.failedToParseJSON(outputText)
        }

        do {
            return try JSONDecoder().decode(GuideResponse.self, from: data)
        } catch {
            throw AIClientError.failedToParseJSON(outputText)
        }
    }
}

// MARK: - OpenAI Request Models

private struct OpenAIRequest: Codable {
    let model: String
    let input: [OpenAIInputMessage]
    let max_output_tokens: Int
    let store: Bool
}

private struct OpenAIInputMessage: Codable {
    let role: String
    let content: [OpenAIContentItem]
}

private struct OpenAIContentItem: Codable {
    let type: String
    let text: String?
    let image_url: String?
}

// MARK: - OpenAI Response Models

private struct OpenAIResponse: Codable {
    let output: [OpenAIOutputItem]
}

private struct OpenAIOutputItem: Codable {
    let content: [OpenAIOutputContentItem]?
}

private struct OpenAIOutputContentItem: Codable {
    let type: String
    let text: String?
}
