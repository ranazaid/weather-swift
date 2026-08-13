# Weather App

Clean-MVC weather app for iOS — current conditions with animated, state-driven backgrounds, hourly and 5-day forecasts, city search, and automatic local weather.

![CI](https://github.com/ranazaid/weather-swift/actions/workflows/ci.yml/badge.svg) ![Swift](https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white) ![Platform](https://img.shields.io/badge/iOS-16%2B-blue) ![Architecture](https://img.shields.io/badge/Architecture-MVC-orange) ![License](https://img.shields.io/badge/License-MIT-green)

| ![](Screenshots/1.png) | ![](Screenshots/2.png) | ![](Screenshots/3.png) |
|---|---|---|

## Features

- **Live current conditions** — temperature, feels-like, humidity and wind, with a full-screen background gradient and SF Symbol that change with the weather state
- **Smooth condition animations** — the gradient crossfades and the weather symbol springs into place whenever conditions change
- **Hourly forecast** — next 12 hours in a horizontal collection view
- **5-day forecast** — daily highs/lows with per-day conditions in a compact table
- **City search** — debounced search sheet backed by the service's geocoding
- **Automatic local weather** — CoreLocation one-shot fix on launch, with a graceful fallback city when location access is unavailable
- **Real API client + offline mock** — `OpenWeatherService` talks to api.openweathermap.org over URLSession; `MockWeatherService` generates stable, believable weather per city so the app runs keyless and offline by default

## Architecture

A deliberate, disciplined take on **MVC** — the pattern often gets blamed for "massive view controllers", so this project shows the clean version. Controllers own the view hierarchy and coordinate loading; all weather data comes from the model layer behind a `WeatherService` protocol; views are passive and only render what they're given. Swapping the real OpenWeather client for the offline mock is a one-line change in `AppEnvironment`, because both sides implement the same protocol.

```
WeatherApp/
├── App/            AppDelegate, SceneDelegate
├── Models/         WeatherModels (City, conditions, forecasts, report)
├── Controllers/    WeatherViewController, CitySearchViewController
├── Views/          GradientBackgroundView, CurrentConditionsView, forecast cells
├── Services/       WeatherService protocol, OpenWeatherService, MockWeatherService,
│                   LocationService, AppEnvironment
└── Support/        WeatherTheme (gradients + symbols per state), Formatters
```

## Getting Started

Open `WeatherApp.xcodeproj` in Xcode 15+ and run. No dependencies, no configuration — all data is mocked locally.

To use live data instead, add your [OpenWeather](https://openweathermap.org/api) key to the app's Info.plist under `OpenWeatherAPIKey` — `AppEnvironment` switches to the real `OpenWeatherService` automatically when a key is present.

---

Built by [Zaid Mubbasher](https://github.com/ranazaid) · [Portfolio](https://zaid-mubbashar.vercel.app) · [LinkedIn](https://www.linkedin.com/in/zaid-mubbasher-353255199)
