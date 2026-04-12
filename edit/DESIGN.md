# Design System Document: The Clinical Editorial

## 1. Overview & Creative North Star
The "Creative North Star" for this design system is **The Empathetic Authority**. 

In healthcare, the intersection of clinical precision and human warmth is where trust is built. This design system departs from the rigid, "boxed-in" layout of traditional medical software. Instead, it adopts an editorial approach: high-contrast typography, vast "breathing room" (whitespace), and a sophisticated layering of surfaces that feel more like physical sheets of fine paper than digital containers. We break the template by using intentional asymmetry—such as deep, immersive headers contrasted against airy, floating content modules—to guide the user’s eye with purpose.

## 2. Colors: Depth and Tonal Sophistication
This palette is anchored in a deep navy and soft whites, designed to reduce cognitive load while highlighting intelligent features through a distinct accent color.

### Core Palette
*   **Primary Deep Navy (`primary_container`: #001b3c):** Reserved for immersive headers and high-level navigation. This provides the "Authoritative" weight of the system.
*   **The AI Accent (`on_tertiary_container`: #3280f9):** A vibrant, clear blue used exclusively for 'AI Analysis' and high-intelligence actions. It signals innovation without breaking the medical professional tone.
*   **The Soft Whites (`surface`: #f8f9fa, `surface_container_lowest`: #ffffff):** These form the "Empathetic" base of the UI, ensuring the experience feels clean and light.

### The "No-Line" Rule
**Explicit Instruction:** Designers are prohibited from using 1px solid borders for sectioning. Boundaries must be defined solely through background color shifts. 
*   Place a `surface_container_low` (#f3f4f5) section directly against a `surface` (#f8f9fa) background. 
*   The transition of color is the boundary. Lines create visual noise; tonal shifts create harmony.

### The "Glass & Gradient" Rule
To elevate the experience from "standard" to "premium":
*   **Hero Textures:** Use subtle gradients on large CTAs, transitioning from `on_tertiary_container` to `primary_fixed_dim`.
*   **Floating Elements:** For top-level notifications or floating action buttons, use semi-transparent `surface_container_lowest` (#ffffff) with a 20px backdrop-blur to create a "frosted glass" effect.

## 3. Typography: The Editorial Scale
We use **Manrope**, a modern sans-serif that balances geometric precision with a friendly, open aperture.

*   **Display & Headlines (Display-LG to Headline-SM):** Use these to make bold statements. The hierarchy should feel "top-heavy," where the primary question (e.g., "How are you feeling?") is significantly larger than supporting text to provide immediate orientation.
*   **Body & Titles (Title-LG to Body-SM):** Designed for readability. Title-LG is used for card headings to create a clear entry point into data.
*   **Labels (Label-MD to Label-SM):** Used for micro-copy and metadata. These should never be purely black; use `on_surface_variant` (#44474e) to soften the visual impact.

## 4. Elevation & Depth: Tonal Layering
Traditional drop shadows are often a crutch for poor spacing. This system prioritizes **Tonal Layering**.

*   **The Layering Principle:** Stack surfaces to create depth. 
    *   *Base:* `surface` (#f8f9fa)
    *   *Mid-ground:* `surface_container_low` (#f3f4f5)
    *   *Interactive Foreground:* `surface_container_lowest` (#ffffff)
*   **Ambient Shadows:** When a card must float (e.g., a modal or a primary AI insight), use a shadow with a blur radius of 32px-48px at 6% opacity, tinted with the `on_surface` color.
*   **The "Ghost Border" Fallback:** If a container requires further definition (e.g., a search input), use the `outline_variant` (#c4c6cf) at **15% opacity**. A 100% opaque border is considered a design failure in this system.

## 5. Components: Refined Interactivity

### Buttons & Chips
*   **Primary Action (AI Analysis):** High-pill shape (Corner Radius: `full`). Use `on_tertiary_container` with white text.
*   **Symptom Chips:** Use `surface_container_lowest` for the background with a `sm` (0.5rem) or `DEFAULT` (1rem) corner radius. These should feel like soft "pebbles" rather than hard buttons.
*   **Secondary Buttons:** Ghost-style with no background, using `primary_fixed_variant` (#1f477b) for text.

### Input Fields
*   **Search Bar:** Large, rounded (`xl`: 3rem) with a `surface_container_lowest` fill. Ensure generous horizontal padding (2rem) to maintain the "airy" feel. Use a `surface_dim` (#d9dadb) for the icon color.

### Cards & Lists
*   **Rule:** Forbid the use of divider lines. 
*   **Execution:** Separate list items using 8px or 16px of vertical white space. To group content, wrap it in a `surface_container_high` (#e7e8e9) card with a `lg` (2rem) corner radius.

### Specialized Component: The Analysis Module
*   **The "Glass Insight":** A container using a backdrop blur and 80% opacity of `primary_container` (#001b3c). Use this for high-priority AI feedback that "floats" over the symptoms list.

## 6. Do's and Don'ts

### Do
*   **Do** use the `xl` (3rem) corner radius for main containers to create a "friendly" organic feel.
*   **Do** embrace the "Surface Hierarchy." If a screen feels flat, don't add a shadow; change the background color of the section.
*   **Do** ensure high contrast for typography on dark backgrounds (use `inverse_on_surface` for text on navy headers).

### Don't
*   **Don't** use pure black (#000000) for text. Use `on_background` (#191c1d) to keep the look sophisticated and readable.
*   **Don't** cram elements together. If you are unsure, add more whitespace. The "Editorial" look requires "void" space to feel premium.
*   **Don't** use standard Material Design "elevated" shadows. They are too aggressive for this system's soft, clinical aesthetic.