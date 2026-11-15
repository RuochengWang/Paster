import SwiftUI
import AppKit

struct AboutView: View {
    var body: some View {
        VStack(spacing: 16) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 96, height: 96)
            } else {
                Image(systemName: "clipboard.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(AppTheme.accentForeground)
                    .frame(width: 96, height: 96)
                    .background(
                        RoundedRectangle(cornerRadius: 22)
                            .fill(Color(.controlBackgroundColor))
                    )
            }

            Text("Paster")
                .font(.title)
                .fontWeight(.semibold)

            Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown")")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Text("Clipboard History Manager — record text and images,\nsearch, pin, and paste back anytime.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 20)

            Divider()
                .frame(width: 200)

            VStack(spacing: 4) {
                Text("Created by Yuanshan Qi")
                    .font(.callout)
                Text("rcwang@mail.ustc.edu.cn")
                    .font(.callout)
                    .foregroundColor(.secondary)
            }

            Text("Copyright © 2026. All rights reserved.")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 8)
        }
        .padding(32)
        .frame(width: 380)
    }
}
