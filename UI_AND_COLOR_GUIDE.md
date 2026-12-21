# GMS Mobile — UI & Color Palette Reference

> Authoritative design-system reference for **GMS Mobile (`gms_mobile`)**, extracted directly from [app_theme.dart](file:///E:/GS/GS_MOBILE/lib/core/theme/app_theme.dart), [otp_dark_theme.dart](file:///E:/GS/GS_MOBILE/lib/core/theme/otp_dark_theme.dart), [status_badges.dart](file:///E:/GS/GS_MOBILE/lib/widgets/status_badges.dart), and [intro_silk.dart](file:///E:/GS/GS_MOBILE/lib/widgets/intro_silk.dart). Use this file as the single source of truth when building or updating screens and components.

---

## 1. Core Brand Palette — Glacier Blue (6 Tokens)

The entire application—both the **dark Intro → Login → OTP flow** and the **light internal portal**—is anchored to the **Glacier Blue** palette (`assets/COLOR/Glacier_blue.jpg`) defined in `AppColors` and `AppGradients`:

| Token | Hex | Role |
|---|---|---|
| `abyssNavy` (`obsidian`) | `#0A1F44` | Primary dark canvas, primary ink on light surfaces, dark button text |
| `oceanBlue` (`deepSlate`) | `#0D3E7C` | Secondary text on light surfaces, dark card/input surface, hero gradient |
| `cobaltBlue` (`primary`) | `#1579E6` | Focus rings, primary icons/accents, active indicators |
| `skyBlue` (`glacierCyan`) | `#5BAFF9` | Signature CTA button fill, active highlights, OTP focus ring |
| `softIce` (`silverGray`) | `#B9DEFF` | Card/input borders, secondary text on dark surfaces, disabled light fills |
| `frostMist` (`iceMist`) | `#EAF6FF` | Light page gradient base (`bgPage`), primary text on dark surfaces |

### Background Gradients (`AppGradients`)
- **`lightPageBackground`**: `#EAF6FF` → `#D4E9FF` → `#F4FAFF` (applied across all internal screens via `AppShell`)
- **`darkHeroCard`**: `#0A1F44` → `#0D3E7C` → `#1257AD` (Hero greeting card & Assignment Confirmation header)
- **`darkAuthBackground`**: `#0A1F44` → `#0B2A59` → `#06132B` (Intro / Login / OTP / Verified flow)

---

## 2. Light Portal Theme (`AppColors` & `AppTheme.lightTheme`)

Used across all authenticated screens (Employee Dashboard, Admin Dashboard, Submit Grievance, Grievance Detail, Notifications, Manage, Super Admin).

### Surfaces & Borders

| Token | Hex | Usage |
|---|---|---|
| `bgPage` | `#F3F7FA` | Scaffold / page background |
| `bgSurface` | `#FFFFFF` | Cards, inputs, AppBar, dialogs, bottom sheets |
| `bgSubtle` | `#EAF1F6` | Secondary containers, subtle pills (`LOW`, `SUBMITTED`, `Anonymous`) |
| `borderColor` | `#D5E1EA` | Card borders, input borders, dividers, outlined button borders |
| `borderFocus` | `#75C2DB` (`glacierCyan`) | Focused input ring (`width: 1.8`) |

### Typography Colors (Light)

| Token | Hex | Usage |
|---|---|---|
| `textPrimary` | `#1C1F23` (`obsidian`) | Headings, titles, primary body text |
| `textSecondary` | `#343A44` (`deepSlate`) | Subtitles, descriptions, input labels, `bodySmall` |
| `textMuted` | `#4A5464` (`slateCharcoal`) | Input hints, metadata, folder/category captions |

### Brand & Interactive Accents

| Token | Hex | Usage |
|---|---|---|
| `primary` | `#75C2DB` (`glacierCyan`) | ElevatedButton fill, focus borders, active status pills |
| `primaryAccent` | `#56AECB` | Deeper cyan accent |
| `primaryHover` | `#343A44` (`deepSlate`) | Hover state |
| `primarySoft` | `#E4F2F7` | Soft cyan pill background (`MEDIUM`, `IN PROGRESS`, info banners) |
| `tealAccent` | `#75C2DB` (`glacierCyan`) | Alias for `glacierCyan` |
| `tealSoft` | `#E8F5F9` | Soft cyan tint |

### Semantic Status Colors

| State | Foreground (`AppColors`) | Background (`*Soft`) | Usage |
|---|---|---|---|
| **Success** | `#4D6B17` (`success`, Olive Luxe) | `#F5FAE6` (`successSoft`, Cream-Sage) | `RESOLVED`, `CLOSED`, `Active`, success `AlertBanner`, Resolved KPI (`#7A9F2A` accent, `#D9EC9A` soft border) |
| **Warning** | `#B45309` (`warning`) | `#FFFBEB` (`warningSoft`) | `HIGH`, `IN REVIEW`, warning `AlertBanner` |
| **Danger** | `#B91C1C` (`danger`) | `#FEF2F2` (`dangerSoft`) | `URGENT`, `OVERDUE`, `Inactive`, error `AlertBanner`, validation errors |
| **Info** | `#75C2DB` (`primary`) | `#E4F2F7` (`primarySoft`) | `MEDIUM`, `IN PROGRESS`, info `AlertBanner` |
| **Neutral** | `#343A44` (`textSecondary`) | `#EAF1F6` (`bgSubtle`) | `LOW`, `SUBMITTED`, `Anonymous` |

---

## 3. Dark Onboarding & Auth Theme (`OtpDarkColors` & `OtpDarkTheme`)

Used for the **Intro → Login → OTP Verification → Verified** flow so it stays visually synced with the rest of the system using dark-canvas contrast.

### Dark Surface & Accent Mapping

| Token (`OtpDarkColors`) | Maps To | Hex | Usage |
|---|---|---|---|
| `background` | `AppColors.obsidian` | `#1C1F23` | Top gradient stop & scaffold background |
| `backgroundEnd` | Deep obsidian shade | `#15181C` | Bottom gradient stop (`OtpDarkTheme.backgroundGradient`) |
| `surface` | `AppColors.deepSlate` | `#343A44` | Dark cards, input containers, snackbar fill |
| `surfaceElevated` | `AppColors.slateCharcoal` | `#4A5464` | Elevated dark surfaces & trailing ribbons |
| `borderSubtle` | `AppColors.slateCharcoal` | `#4A5464` | Default borders on dark inputs/OTP boxes |
| `accentYellow` / `buttonGold` | `AppColors.glacierCyan` | `#75C2DB` | Primary CTA fill, focus border, cursor, dots, brand mark |
| `buttonGoldPressed` | `AppColors.iceMist` | `#CBDCE8` | Pressed state on primary CTA |
| `buttonDisabledBg` | `AppColors.deepSlate` | `#343A44` | Disabled CTA background |
| `buttonDisabledText` | `AppColors.steelGray` | `#6D727F` | Disabled CTA label |
| `textPrimary` | `AppColors.iceMist` | `#CBDCE8` | Headings, phone/OTP text, primary copy |
| `textSecondary` | `AppColors.silverGray` | `#9D9DA1` | Subtitles, helper copy |
| `textMuted` | `AppColors.steelGray` | `#6D727F` | Captions, placeholders |
| `textDark` | `AppColors.obsidian` | `#1C1F23` | Text on `glacierCyan` buttons |
| `error` | `AppColors.danger` | `#B91C1C` | Wrong OTP border & error message |
| `backdropScrim` | Translucent obsidian | `#C21C1F23` | Loading overlay scrim (`BouncingDotsOverlay`) |

### Intro Silk Backdrop Gradients (`gmsIntroFolds`)

Layered cubic-Bézier silk waves in `lib/widgets/intro_silk.dart`:
- Fold 0: `#16191D` → `#111317`
- Fold 1: `#282E36` → `#1C1F23`
- Fold 2: `#343A44` → `#232830`
- Fold 3: `#4A5464` → `#343A44`
- Fold 4: `#75C2DB` → `#4A5464`
- Fold 5: `#CBDCE8` → `#6D727F`
- Fold 6: `#22272E` → `#1C1F23`

---

## 4. Radii, Spacing & Shadows

### Border Radii (`AppRadii`)

| Token | Value | Usage |
|---|---|---|
| `AppRadii.sm` | `14.0` | Text fields, OTP boxes, snackbars, small containers |
| `AppRadii.md` | `20.0` | Cards, `GrievanceCard`, `AlertBanner` |
| `AppRadii.lg` | `26.0` | Bottom sheets, large hero panels |
| `AppRadii.pill` | `999.0` | Pill badges (`StatusPill`), ticket chip, `StadiumBorder` buttons |

### Auth Spacing (`OtpDarkSpacing`)

- `horizontalPadding`: `24.0`
- `buttonHeight`: `52.0`
- `buttonRadius`: `AppRadii.pill` (`999.0`)
- `fieldRadius` / `otpBoxRadius`: `AppRadii.sm` (`14.0`)
- `otpBoxWidth`: `48.0`, `otpBoxHeight`: `56.0`

### Shadows (`AppShadows`)

- **`AppShadows.card`**: `AppColors.obsidian` at `5%` alpha, `blurRadius: 14`, `offset: (0, 4)`
- **`AppShadows.elevated`**: `AppColors.obsidian` at `14%` alpha, `blurRadius: 24`, `offset: (0, 10)`

---

## 5. Typography Scale (`AppTheme.lightTheme`)

| Style | Size | Weight | Line Height | Color |
|---|---|---|---|---|
| `headlineSmall` | `22` | `w700` | `1.30` | `textPrimary` (`#1C1F23`) |
| `titleLarge` | `20` | `w700` | `1.30` | `textPrimary` (`#1C1F23`) |
| `titleMedium` | `17` | `w700` | `1.35` | `textPrimary` (`#1C1F23`) |
| `bodyLarge` | `16` | `w400` | `1.50` | `textPrimary` (`#1C1F23`) |
| `bodyMedium` | `15` | `w400` | `1.45` | `textPrimary` (`#1C1F23`) |
| `bodySmall` | `13.5` | `w500` | `1.40` | `textSecondary` (`#343A44`) |
| `labelLarge` | `15` | `w700` | — | `textPrimary` (`#1C1F23`) |
| `AppBarTheme.titleTextStyle` | `18` | `w700` | — | `textPrimary` (`#1C1F23`) |

---

## 6. Component & Motion Guidelines

### Buttons
- **Primary (`ElevatedButton`)**: `StadiumBorder()`, `glacierCyan` (`#75C2DB`) fill, `obsidian` (`#1C1F23`) text, `elevation: 0`.
  - Light disabled: `iceMist` (`#CBDCE8`) fill / `slateCharcoal` (`#4A5464`) text.
  - Dark disabled: `deepSlate` (`#343A44`) fill / `steelGray` (`#6D727F`) text.
- **Secondary (`OutlinedButton`)**: `StadiumBorder()`, `bgSurface` (`#FFFFFF`) fill, `borderColor` (`#D5E1EA`, `width: 1.2`) border, `obsidian` text.
- **Text (`TextButton`)**: `StadiumBorder()`, `obsidian` text.

### Inputs
- `filled: true`, `AppRadii.sm` (`14.0`) corners, `contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 15)`.
- Focus border: `glacierCyan` (`#75C2DB`), `width: 1.8`.
- Error border: `danger` (`#B91C1C`), `width: 1.0` (focused: `1.5`).

### Cards & Badges
- **Card**: `bgSurface` (`#FFFFFF`), `AppRadii.md` (`20.0`), `1px` `borderColor` (`#D5E1EA`), `AppShadows.card`.
- **`StatusPill`**: Pill shape (`999`), `1px` border at `30%` foreground alpha, `12px w700` label wrapped in `Flexible` with `TextOverflow.ellipsis`.
- **`GrievanceCard` header**: Uses `Wrap(spacing: 6, runSpacing: 6)` for ticket ID + status/priority/overdue/anonymous badges so narrow viewports wrap cleanly without horizontal `RenderFlex` overflow.

### Motion & Transitions (`OtpDarkDurations` & `AppTheme`)
- **Intro → Login**: `CustomTransitionPage` (`440ms`, `Curves.easeOutCubic` fade + `0.05` vertical slide) paired with `Hero(tag: 'gms_brand_mark')`.
- **Keyboard Slide (Login)**: `280ms` (`OtpDarkDurations.keyboardSlide`) smooth alignment shift above soft keyboard.
- **Portal Routes**: `CupertinoPageTransitionsBuilder` for Android & iOS.
