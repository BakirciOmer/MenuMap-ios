# MenuMap — Product Overview

MenuMap is an iOS app that lets users discover restaurants and cafés by viewing their digital menus on a map. Users can browse place markers by city, tap a marker to open the menu URL in an in-app browser, and submit new places for admin review. A QR scanner is included so users can capture menu links from physical QR codes.

## Core User Flows
- **Browse**: Select a city, explore the map, tap a place marker to open its menu
- **Search**: Filter places by name within the selected city
- **Submit**: Authenticated users pin a location on the map, enter the place name, menu URL, and categories, then submit for admin approval
- **Admin review**: Admins approve or reject pending submissions; approved places go live immediately via Firestore transaction
- **Profile**: View contribution stats (approved / pending count), change app theme, submit feedback, delete account

## Auth
Email/password with mandatory email verification, plus Apple Sign-In. Unauthenticated users can browse but cannot submit places.

## Language
The app UI is in **Turkish**. In-code MARK comments, variable names, and Firestore field names mix Turkish and English — follow the existing pattern in the file being edited.
