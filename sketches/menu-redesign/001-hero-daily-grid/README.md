## Variant: Hero Daily Grid

### Design stance
Keep the main menu as a single clear home screen: big Play button, Daily Challenge as the retention card, and secondary actions in a compact 2×2 grid.

### Key choices
- Layout: title → character card → Play → Daily Challenge → 2×2 secondary grid → ad.
- Typography: large game title, compact tile labels.
- Color: existing teal primary action, gold daily/reward emphasis, dark secondary cards.
- Interaction: Play is the dominant action; Daily Challenge has its own play affordance.

### Trade-offs
- Strong at: organizing many items without tabs, preserving the current home-screen feel.
- Weak at: all secondary actions are visible, so the screen is still moderately dense.

### Best for
- Fast implementation in Flutter with minimal navigation architecture changes.
