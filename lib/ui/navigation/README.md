# ui/navigation

- `expanding_page_route.dart`: `ExpandingPageRoute`, a page that grows out of a tile and back.
- `app_page_route.dart`: `AppPageRoute`, the one route for full screens, and
  `AppPageTransitionsBuilder`, which gives every other page route the same movement (it is in the
  theme).
- `app_page_transition.dart`: `AppPageTransition`, the look: in from the right, out to the right,
  rounded corners, a slight scale-down, the page below at a parallax under a scrim.
- `back_gesture.dart`: `BackGestureArea`, Android's predictive back and the edge swipe on iOS.

Push with `pushPage` (`app/push_page.dart`), which uses `AppPageRoute`; never with `MaterialPageRoute` or `CupertinoPageRoute`. A page that must
not be left yet uses a `PopScope`; it then keeps still under the gesture.
