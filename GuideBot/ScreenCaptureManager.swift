//
//  ScreenCaptureManager.swift
//  GuideBot
//
//  Created by Varun Parekh on 7/3/26.
//

import Foundation
import AppKit
import ScreenCaptureKit

final class ScreenCaptureManager {
    enum ScreenCaptureError: Error, LocalizedError {
        case noDisplayFound
        case failedToCreateBitmap
        case failedToCreatePNGData
        case failedToCreateDirectory

        var errorDescription: String? {
            switch self {
            case .noDisplayFound:
                return "No display found to capture."
            case .failedToCreateBitmap:
                return "Failed to convert screenshot into bitmap format."
            case .failedToCreatePNGData:
                return "Failed to convert screenshot into PNG data."
            case .failedToCreateDirectory:
                return "Failed to create screenshots folder."
            }
        }
    }

    func captureMainDisplay() async throws -> NSImage {
        let content = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: true
        )

        guard let display = content.displays.first else {
            throw ScreenCaptureError.noDisplayFound
        }

        let filter = SCContentFilter(display: display, excludingWindows: [])

        let configuration = SCStreamConfiguration()
        configuration.width = display.width
        configuration.height = display.height
        configuration.showsCursor = true

        let cgImage = try await SCScreenshotManager.captureImage(
            contentFilter: filter,
            configuration: configuration
        )

        let size = NSSize(
            width: cgImage.width,
            height: cgImage.height
        )

        return NSImage(cgImage: cgImage, size: size)
    }

    func saveScreenshot(_ image: NSImage) throws -> URL {
        let fileManager = FileManager.default

        let appSupportURL = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )

        let folderURL = appSupportURL
            .appendingPathComponent("GuideBot", isDirectory: true)
            .appendingPathComponent("Screenshots", isDirectory: true)

        if !fileManager.fileExists(atPath: folderURL.path) {
            do {
                try fileManager.createDirectory(
                    at: folderURL,
                    withIntermediateDirectories: true
                )
            } catch {
                print("Directory creation error:", error)
                throw ScreenCaptureError.failedToCreateDirectory
            }
        }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"

        let filename = "screenshot_\(formatter.string(from: Date())).png"
        let fileURL = folderURL.appendingPathComponent(filename)

        guard let tiffData = image.tiffRepresentation else {
            throw ScreenCaptureError.failedToCreateBitmap
        }

        guard let bitmap = NSBitmapImageRep(data: tiffData) else {
            throw ScreenCaptureError.failedToCreateBitmap
        }

        guard let pngData = bitmap.representation(
            using: .png,
            properties: [:]
        ) else {
            throw ScreenCaptureError.failedToCreatePNGData
        }

        try pngData.write(to: fileURL)

        return fileURL
    }

    func captureAndSaveMainDisplay() async throws -> URL {
        let image = try await captureMainDisplay()
        return try saveScreenshot(image)
    }
}
