<p align="center">
  <img src="docs/images/icon.png" width="96" alt="App icon: a magnifying glass over a plate with a fork and knife">
</p>

<h1 align="center">Recipe Finder</h1>

<p align="center">
  Search recipes from <a href="https://www.edamam.com">Edamam</a> on your iPhone.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-15%2B-C9400B" alt="iOS 15 or later">
  <img src="https://img.shields.io/badge/Swift-5-F05138" alt="Swift 5">
  <img src="https://img.shields.io/badge/UI-UIKit-2396F3" alt="UIKit">
  <img src="https://img.shields.io/badge/architecture-VIPER-555" alt="VIPER">
  <img src="https://img.shields.io/badge/dependencies-none-2EA44F" alt="No dependencies">
</p>

## Screenshots

| Start | Results | Dark Mode, Vegan filter | Details |
| :---: | :---: | :---: | :---: |
| <img src="docs/images/start.png" width="200" alt="Start screen with an empty search field and four filters"> | <img src="docs/images/results.png" width="200" alt="Pasta recipes with pictures, sources and health labels"> | <img src="docs/images/results-dark.png" width="200" alt="Vegan pasta recipes in Dark Mode"> | <img src="docs/images/details.png" width="200" alt="A recipe with its picture, health labels and ingredients"> |

## Features

- **Search** by ingredient or dish, in English letters. Other input is explained instead of being sent.
- **Filters** for low sugar, keto and vegan recipes. Changing the filter repeats the search on screen.
- **Recent searches.** The last ten that found something are offered while the search field is empty.
- **Endless scrolling.** The next recipes load shortly before you reach the end of the list.
- **Details** with the ingredients, a link to the full recipe, and sharing.
- **Clear messages** when there are no results, no connection or an error, with a way to try again.
- **Dark Mode and Dynamic Type.**

## Getting started

You need Xcode 15 or later. There are no packages or pods to install.

1. Clone the repository.
2. Create a free *Recipe Search API* application at [developer.edamam.com](https://developer.edamam.com).
3. Copy the settings file, and put your application ID and key in the copy:

   ```sh
   cp Config/Secrets.example.xcconfig Config/Secrets.xcconfig
   ```

   If *Active User Tracking* is on for your application, also fill in `EDAMAM_USER_ID` with any short name.

4. Open `RecipeFinder.xcodeproj`, choose an iPhone simulator and press **⌘R**.

`Secrets.xcconfig` is ignored by git, so keys stay out of the repository.

**No keys yet?** In *Product › Scheme › Edit Scheme › Run › Arguments*, tick `-useSampleData`. The app then uses a few built-in recipes. Try searching for "tomato".

To run on a real iPhone, choose your own team under *Signing & Capabilities*.

## Architecture

The app uses **VIPER**. Each screen is a module whose parts have one job each:

```mermaid
flowchart LR
    View -->|user actions| Presenter
    Presenter -->|what to show| View
    Presenter -->|asks for data| Interactor
    Presenter -->|where to go| Wireframe
    Interactor --> Service[RecipeService] --> API[(Edamam)]
    Interactor --> History[SearchHistoryStore]
```

| Part | Its one job |
| --- | --- |
| **View** | Draws what it is given and reports taps. Makes no decisions. |
| **Interactor** | Fetches recipes and remembers searches. |
| **Presenter** | Makes the decisions and prepares text for display. Has no UIKit code, so it is easy to test. |
| **Entity** | Plain values: `Recipe`, `RecipeFilter`, `SearchQuery`. |
| **Wireframe** | Moves to other screens. |
| **Module** | Creates the parts and connects them. |

The details screen has no interactor, because its recipe arrives complete from the search.

Practices followed throughout:

- Parts talk to each other through protocols, and receive what they need when they are created.
- A view owns its presenter. Presenters and wireframes point back weakly, so closed screens are freed from memory.
- The search screen's state is a single value (`message`, `loading` or `results`), so states can't conflict.
- A new search cancels the old one, and late answers are ignored.
- Everything is as private as it can be, and classes are `final`.

### How paging works

- Edamam sends the address of the next page with each answer. The app stops when there is none.
- Every request carries the API keys, so that address is only followed over https and to Edamam itself.
- The next page is requested five rows before the end, and never twice at the same time.
- A recipe that appears on two pages is shown once.
- If a page fails, the results stay on screen with a button to try again.

## Project structure

```text
RecipeFinder
├── Application      App start, and the services shared by the modules
├── Modules
│   ├── RecipeSearch     Module, Entity, Interactor, Presenter, View, Wireframe
│   └── RecipeDetails    Module, Presenter, View, Wireframe
├── Services         Edamam API, network client, image loading, search history
├── Common           Small shared helpers
└── Resources        Icon, colours, Info.plist
RecipeFinderTests    Unit tests
RecipeFinderUITests  The main journeys, with sample or real recipes
Config               Build settings and API keys
```

## Tests

Press **⌘U**. These tests need no API keys:

- **Unit tests** cover searching, filters, paging, cancelling, errors, threading, recent searches, links, requests and decoding. They also check that closed screens are freed from memory.
- **UI tests** search, filter, open a recipe, share it, open its website, reuse a recent search, and check the messages for invalid text, no results and no connection. Opening the website needs a connection.

The **live tests** use the real Edamam API with your keys. They are skipped by default, because they use up your plan's limit. To run them, tick `RUN_LIVE_API_TESTS` in *Product › Scheme › Edit Scheme › Test › Arguments*. They check complete recipes, the second page, every filter, no results and refused keys, and then use the app itself with real recipes. Tick `SCREENSHOT_DIR` as well to renew the screenshots above.

## API

`GET https://api.edamam.com/api/recipes/v2` ([documentation](https://developer.edamam.com/edamam-docs-recipe-api))

| Parameter | Value |
| --- | --- |
| `type` | `public` |
| `q` | Search text |
| `health` | `low-sugar`, `keto-friendly` or `vegan`, left out for *All* |
| `field` | Repeated once for each recipe field the app uses, to keep answers small |

Your application ID and key are sent with HTTP Basic authentication, in the `Authorization` header. They never appear in an address, which could end up in a log. The user name from `EDAMAM_USER_ID`, when there is one, is sent in the `Edamam-Account-User` header. Answers and pictures are never stored on disk.

| Answer | What the app does |
| --- | --- |
| Recipes | Shows them. A malformed recipe is skipped, and the rest still appear. |
| No recipes | Suggests another word, or removing the filter |
| `401`, `403` | Says that Edamam refused the request |
| `429` | Asks the user to wait a minute |
| Anything else, or no connection | Explains the problem and offers to try again |

### Attribution

Edamam's terms require its official badge wherever its data is shown. `EdamamBadgeView` puts it above the results, where it stays visible while they scroll, and at the end of each recipe. The artwork is unchanged from [Edamam's attribution page](https://developer.edamam.com/attribution): the transparent version, and the white one in Dark Mode. Recipes also name their publisher and link to the original page.

### Before publishing the app

Move the API keys to a server of your own. The app contains the keys it was built with, and they can be extracted from it. For the same reason, don't share builds or the `build` and `DerivedData` folders.
