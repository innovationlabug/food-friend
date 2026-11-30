# Pending Work Checklist

A clean checklist of what is still pending across [SPEC.md](file:///c:/Users/luisr/food-friend/SPEC.md), [PLANNING.md](file:///c:/Users/luisr/food-friend/PLANNING.md), [FEATURES.md](file:///c:/Users/luisr/food-friend/FEATURES.md), and the open GitHub Issues (`innovationlabug/food-friend`).

---

## 1. Open GitHub Issues & Delivery Closure (Before Dec 9)

### Issue #2 & Issue #4 — Administrative Closure & `README.md` Sync
- [x] Close Issue #2 on GitHub referencing the completed commits (`4b3b070`, `7373b6b`, `4df2730`, `57a66da`).
- [x] Update `README.md` to reflect current `main` (update local recipe count from `23` to `51` and add `GTQ` home-vs-takeout comparison, health goals, multi-day planner, and experience modes).

### Issue #3 / FEAT-8 — Real-World Household Validation
- [ ] Run end-to-end tests of the live web app on phones with $\ge 5$ Guatemalan households (own fridge/pantry photos, real supermarket receipt, and selecting a recipe to cook).
- [ ] Document findings in `docs/feedback/` (what worked, failures on reused containers / market produce / POS receipts, UX friction) and apply follow-up fixes.

### Issue #5 — First-2-Minutes Onboarding & Retention Validation
- [ ] Merge/finalize `feat/experience-modes-and-toggles` and highlight one primary first-2-minutes flow on `HomeScreen` (upload receipt or photo -> see what to cook today and `GTQ` savings vs. takeout).
- [ ] During the $\ge 5$ household tests, record which input method users prefer (receipt, fridge photo, or manual search) and where they hesitate or drop off.
- [ ] Follow up with participants after 2–3 days to verify unprompted repeat usage and identify changes needed for weekly retention.

---

## 2. Unimplemented Items from `SPEC.md` & `PLANNING.md`

### Core Pending Spec Items
- [ ] **Slowly consumed ingredients (amount & expiration tracking):** Add UI and expiration/low-stock alerts using the existing `Ingredient` fields (`amountValue`, `amountUnit`, `expirationDate`, `isBestBefore`).
- [ ] **Physical Android device testing:** Build APK and verify camera, gallery, local storage, and responsive layout on real Android phones.

### Future / Backlog Ideas
- [ ] **Consumption-rate heuristics:** Predict ingredient depletion from cooking frequency (`timesUsed`, `lastUsed`, and recipe history) beyond simple post-cooking deduction.
- [ ] **Classic OCR spike for receipts:** Evaluate classic OCR preprocessing/extraction before or instead of LLM calls in `/api/parse-receipt`.
- [ ] **Spanish-native external recipe API:** Replace or supplement TheMealDB fallback with a Spanish-language recipe API.
- [ ] **Detailed cooking instructions:** Add *Cooking for Engineers*-style structured step-by-step recipe views.
- [ ] **UI/UX polish pass:** Apply targeted clarity and usability adjustments from household validation feedback.
