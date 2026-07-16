//
//  WindowLifeCycleObserver.swift
//  GuideBot
//
//  Created by Varun Parekh on 7/2/26.
//

import SwiftUI
import AppKit

struct WindowLifecycleObserver: NSViewRepresentable {
    let onClose: () -> Void
    let onMiniaturize: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(
            onClose: onClose,
            onMiniaturize: onMiniaturize
        )
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()

        DispatchQueue.main.async {
            if let window = view.window {
                context.coordinator.attach(to: window)
            }
        }

        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            if let window = nsView.window {
                context.coordinator.attach(to: window)
            }
        }
    }

    final class Coordinator {
        private let onClose: () -> Void
        private let onMiniaturize: () -> Void

        private weak var observedWindow: NSWindow?
        private var observers: [NSObjectProtocol] = []

        init(
            onClose: @escaping () -> Void,
            onMiniaturize: @escaping () -> Void
        ) {
            self.onClose = onClose
            self.onMiniaturize = onMiniaturize
        }

        func attach(to window: NSWindow) {
            guard observedWindow !== window else { return }

            removeObservers()
            observedWindow = window

            let closeObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                self?.onClose()
            }

            let miniaturizeObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didMiniaturizeNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                self?.onMiniaturize()
            }

            observers = [closeObserver, miniaturizeObserver]
        }

        private func removeObservers() {
            for observer in observers {
                NotificationCenter.default.removeObserver(observer)
            }

            observers.removeAll()
        }

        deinit {
            removeObservers()
        }
    }
}
