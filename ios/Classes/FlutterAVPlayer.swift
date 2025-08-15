//
//  FlutterAVPlayer.swift
//  flutter_to_airplay
//
//  Created by Junaid Rehmat on 22/08/2020.
//

import Foundation
import UIKit
import AVKit
import MediaPlayer
import Flutter

final class FlutterAVPlayer: NSObject, FlutterPlatformView {
    private let playerVC = AVPlayerViewController()

    init(frame: CGRect,
         viewIdentifier: CLongLong,
         arguments: Dictionary<String, Any>,
         binaryMessenger: FlutterBinaryMessenger)
    {
        super.init()

        // Configure the player from either a remote URL or a local asset/file
        if let urlString = arguments["url"] as? String,
           let url = URL(string: urlString) {
            playerVC.player = AVPlayer(url: url)
        } else if let filePath = arguments["file"] as? String {
            // Try to resolve Flutter asset -> actual path first
            if let flutterVC = Self.getFlutterViewController() {
                let lookUpKey = flutterVC.lookupKey(forAsset: filePath)
                if let resolvedPath = Bundle.main.path(forResource: lookUpKey, ofType: nil) {
                    playerVC.player = AVPlayer(url: URL(fileURLWithPath: resolvedPath))
                } else {
                    // Fallback: treat filePath as an absolute/relative file URL (Issue#29 behavior)
                    playerVC.player = AVPlayer(url: URL(fileURLWithPath: filePath))
                }
            } else {
                // If we can't locate the FlutterViewController, still try the raw path
                playerVC.player = AVPlayer(url: URL(fileURLWithPath: filePath))
            }
        }

        // Only start if a player exists
        playerVC.player?.play()
    }

    func view() -> UIView {
        return playerVC.view
    }
}

// MARK: - Helpers
private extension FlutterAVPlayer {
    /// Finds the app's current FlutterViewController in a safe, iOS 13+ friendly way
    /// without touching AppDelegate.window (avoids optional-chaining/compiler issues).
    static func getFlutterViewController() -> FlutterViewController? {
        // 1) Search key window via connected scenes (iOS 13+)
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            if let root = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController {
                if let flutter = findFlutterVC(from: root) { return flutter }
            }
        }

        // 2) Fallback: older API that still works if connectedScenes is empty
        if let root = UIApplication.shared.windows.first(where: { $0.isKeyWindow })?.rootViewController {
            if let flutter = findFlutterVC(from: root) { return flutter }
        }

        return nil
    }

    /// Walks the presented stack and common container types to find a FlutterViewController.
    static func findFlutterVC(from root: UIViewController?) -> FlutterViewController? {
        guard let root = root else { return nil }
        if let fvc = root as? FlutterViewController { return fvc }
        if let presented = root.presentedViewController, let fvc = presented as? FlutterViewController {
            return fvc
        }
        // Also check common containers
        if let nav = root as? UINavigationController {
            return findFlutterVC(from: nav.visibleViewController ?? nav.topViewController)
        }
        if let tab = root as? UITabBarController {
            return findFlutterVC(from: tab.selectedViewController)
        }
        // As a last try, scan children
        for child in root.children {
            if let fvc = findFlutterVC(from: child) { return fvc }
        }
        return nil
    }
}
