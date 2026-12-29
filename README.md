# Mashinarium

[Українською](README.uk.md)

A native macOS app for finding interesting projects on GitHub without reading code. It shows what a project does, who makes it and how alive it is, in plain words and in one calm window.

The app is in early development.

## What it can do

- **Discover** shows the most popular projects created in the last seven days.
- **Search** looks through all public projects on GitHub while you type, by name, description, `#topic` or `@author`. Results can be narrowed by language, stars and age, and sorted by stars, forks or last update.
- **Project pages** collect the essentials: a short digest of the README, pictures, stars, contributors, languages and the latest release. A click on a picture enlarges it, and the arrow keys lead to the others.
- **Saved** keeps the projects you want to come back to.
- The interface follows the system language: English or Ukrainian.

The button for launching a project is only a placeholder for now.

## Privacy

The app needs no account and asks for no password or token. It reads public data from GitHub and loads the pictures a project shows in its README, wherever they are hosted. Saved projects, recent searches and the cache stay on your Mac.

GitHub limits requests without an account to 60 an hour, and searches to 10 a minute. The app caches what it has loaded and tells you when a limit is reached.

## Run it

You need macOS 14 or newer and Apple's Command Line Tools with Swift 6 (`xcode-select --install`). Xcode is not required.

```sh
git clone https://github.com/Nik-Dushenko-DKilka/Mashinarium.git
cd Mashinarium
scripts/dev.sh
```

The script builds the app, opens it and reloads the interface whenever a source file changes. There is no ready-made download yet, but `scripts/build.sh ~/Desktop` puts the finished app on your desktop.

## Development

| Command | What it does |
|---|---|
| `scripts/build.sh` | Builds the finished app. Name a folder to put it there. |
| `scripts/setup.sh` | Turns on the checks before every commit and push. Run it once after cloning. |
| `scripts/test.sh` | Runs all tests and prints the coverage. |
| `scripts/test.sh --quality` | Also breaks the code on purpose and counts how many faults the tests notice. Takes several minutes. |
| `scripts/style.sh --fix` | Formats the code. |
| `scripts/check-secrets.sh` | Looks for secrets and personal data. |

| Folder | Contents |
|---|---|
| `Sources/App` | Start of the app and its window |
| `Sources/Core` | GitHub requests, README reading, cache and saved projects |
| `Sources/UI` | Interface |
| `Resources` | Translations |
| `Tests` | Tests, arranged like the sources |

Changes reach `main` only through pull requests with green checks.

Found a security problem? Please [report it privately](https://github.com/Nik-Dushenko-DKilka/Mashinarium/security/advisories/new).
