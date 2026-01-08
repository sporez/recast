# reCast

![Swift](https://img.shields.io/badge/Swift-5.9-orange.svg)
![SwiftUI](https://img.shields.io/badge/SwiftUI-iOS%2017-blue.svg)
![Platform](https://img.shields.io/badge/Platform-iOS-lightgrey.svg)
![License](https://img.shields.io/badge/License-MIT-green.svg)

reCast is a modern, feature-rich TMDB (The Movie Database) client built natively for iOS using SwiftUI. It provides a beautiful and intuitive interface for discovering movies and TV shows, managing your watchlist, and creating custom lists.

## ✨ Features

- **Discover**: Browse trending, popular, top-rated, and upcoming movies and TV shows.
- **Search**: Powerful search functionality to find specific content or people.
- **Detailed Info**: View comprehensive details including cast, seasons, episodes, ratings, and more.
- **Custom Lists**: Create and manage your own lists using TMDB's v4 API.
- **Favorites & Watchlist**: Easily access your favorite content and what you want to watch next.
- **Unified List Management**: Reorder and manage all your lists (standard and custom) from a single unified view.
- **Modern UI**: Clean, responsive, and platform-native design using SwiftUI.
- **Dark Mode Support**: Fully optimized for both light and dark appearances.

## 🛠 Tech Stack

- **Language**: Swift
- **UI Framework**: SwiftUI
- **Architecture**: Workspace with Swift Package Manager (SPM) feature module
  - **App Shell**: Minimal app lifecycle management
  - **Feature Package**: Core business logic and UI components
- **Concurrency**: Swift Async/Await
- **Networking**: Custom TMDB API service supporting v3 and v4 endpoints
- **Dependencies**: Minimized external dependencies, relying on standard libraries.

## 🚀 Getting Started

### Prerequisites

- Xcode 15.0 or later
- iOS 17.0 or later
- A TMDB Account and API Key (v3 Key and v4 Access Token)

### Installation

1.  **Clone the repository**
    ```bash
    git clone https://github.com/sporez/reCast.git
    cd reCast
    ```

2.  **Open the Workspace**
    Open `reCast2/reCast2.xcworkspace` in Xcode. Do not open the `.xcodeproj` file directly.

3.  **Configure API Keys**
    - The app requires TMDB API keys to function.
    - You can enter these in the app's Account settings after launching.
    - Alternatively, configure them in `TMDBConfig.swift` if you are developing.

4.  **Build and Run**
    Select the `reCast2` scheme and your target simulator or device, then press `Cmd + R`.

## 📂 Project Structure

The project follows a modular architecture using a Swift Package for the main feature set:

```
reCast/
├── reCast2/                    # Root project directory
│   ├── reCast2.xcworkspace/    # Workspace file
│   ├── reCast2.xcodeproj/      # App shell project
│   ├── reCast2/                # App target source (minimal)
│   └── reCast2Package/         # Feature Package
│       ├── Package.swift
│       └── Sources/
│           └── reCast2Feature/ # Main application code
│               ├── Models/
│               ├── Services/
│               ├── ViewModels/
│               └── Views/
```

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1.  Fork the Project
2.  Create your Feature Branch (`git checkout -b feature/AmazingFeature`)
3.  Commit your Changes (`git commit -m 'Add some AmazingFeature'`)
4.  Push to the Branch (`git push origin feature/AmazingFeature`)
5.  Open a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 🙏 Acknowledgments

- [The Movie Database (TMDB)](https://www.themoviedb.org/) for their extensive API.
