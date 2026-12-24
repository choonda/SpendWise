# UI Design Specification: SpendWise

## 1. Design Concept: "Liquid Glass" (Glassmorphism)
The app will feature a clean, modern **Light Theme** centered around the "Liquid Glass" aesthetic. This style relies on semi-transparent, frosted-glass panels floating over subtle, colorful gradients or soft background textures. It creates a sense of depth and fluidity, making the financial data feel approachable and dynamic.

## 2. Core Visual Principles
*   **Translucency**: Extensive use of frosted glass effects (`BackdropFilter` with blur in Flutter) for cards, app bars, and bottom navigation.
*   **Soft Gradients**: Backgrounds will feature large, soft, pastel gradients to provide color that bleeds through the glass elements.
*   **Subtle Borders**: Glass panels will have very thin (1px), semi-transparent white borders to define their edges against the background.
*   **Vibrant Accents**: High-contrast, vibrant colors (e.g., electric blue, vivid green) will be used sparingly for primary actions (buttons, progress bars, charts) to draw the eye.
*   **Light & Airy**: The overall feel should be weightless, avoiding heavy shadows in favor of soft, diffuse drop shadows.

## 3. Color Palette (Light Theme)

| Element | Color / Description |
| :--- | :--- |
| **Background (Base)** | Off-white or very light gray (e.g., `#F8F9FA`). |
| **Background (Gradients)** | Soft, blurred blobs of Pastel Blue, Mint Green, and Soft Lilac floating on the base background. |
| **Glass Panels** | White with 30-60% opacity (`Colors.white.withOpacity(0.4)`). |
| **Glass Border** | White with 80% opacity (`Colors.white.withOpacity(0.8)`). |
| **Primary Text** | Dark Slate / Near Black (e.g., `#2C3E50`). |
| **Secondary Text** | Cool Gray (e.g., `#7F8C8D`). |
| **Accent / Primary Action** | Vibrant Cyan or Teal (e.g., `#00C9FF` to `#92FE9D` gradient). |
| **Expense / Debt** | Soft Coral / Red (e.g., `#FF7675`). |
| **Income / Settled** | Fresh Green (e.g., `#00B894`). |

## 4. Typography
*   **Font Family**: A clean, geometric sans-serif (e.g., *Poppins*, *Inter*, or *SF Pro Display*).
*   **Headings**: Bold, well-spaced, often used for total balance displays.
*   **Body**: Regular or medium weight, highly legible for transaction lists.

## 5. Component Styling Guidelines

### 5.1 Glass Cards (Dashboards & Summaries)
*   **Implementation**: Use Flutter's `ClipRRect` containing a `BackdropFilter` (blur sigma X: 10, Y: 10).
*   **Child Container**: A `Container` with a semi-transparent white color, a 1px solid white border (`Border.all`), and a soft, spread-out drop shadow (`BoxShadow` with low opacity and high blur radius).
*   **Corner Radius**: Rounded corners (e.g., `BorderRadius.circular(20)`).

### 5.2 Buttons
*   **Primary Buttons**: Solid, vibrant gradients (matching the Accent color) with rounded corners and a slight glow effect.
*   **Secondary/Action Buttons**: Smaller glassmorphic circles or pills with an icon inside.

### 5.3 App Bar & Bottom Navigation
*   **App Bar**: Transparent or heavily blurred glassmorphic header that allows the background gradients to show through when scrolling.
*   **Bottom Nav**: A floating glass "pill" at the bottom of the screen, rather than a full-width solid bar, containing the navigation icons.

### 5.4 Charts & Data Visualization
*   **Line Charts**: Smooth, curved lines (`isCurved: true` in `fl_chart`) using the accent gradient. The area under the line can have a soft, semi-transparent gradient fill.
*   **Progress Bars**: Rounded bars with vibrant fill colors on a glassmorphic track.

## 6. Implementation Notes for Flutter
*   **Performance**: Excessive use of `BackdropFilter` can impact rendering performance on lower-end devices. Ensure the blur effects are optimized and consider providing a "reduce transparency" toggle in settings if performance issues arise during testing.
*   **Backgrounds**: To achieve the liquid look, use an `AnimatedContainer` or a custom painter in the background layer to slowly shift the colored gradients beneath the glass UI.
