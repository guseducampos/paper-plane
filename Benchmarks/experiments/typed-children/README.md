# Typed children experiment

A standalone SwiftUI program that models `ui-dashboard.swift`'s transaction list: a search field over a `ScrollView` of 120 rows, each an `HStack` of an image, a `VStack` of two texts, a spacer, a text, a button and a conditional flag. It draws the list in the round 46 shape, every child an erased slot with typed modifier chains, or with `typed` in the round 48 shape, every row built typed in place inside one slot per row with the conditional still a slot, and also as compiled SwiftUI, and prints the median main-thread CPU time of one update, over 7 changes and 7 changes back after 2 warm-ups, each followed by 120 ms of run loop.

```sh
swiftc -O -target arm64-apple-macosx26.0 main.swift -o children
./children          # slots and native
./children typed    # typed children and native
```

Measured on an M1 Pro at a load average of about 2, three runs of each (change / change back, ms):

| Shape | Search keystroke, filter / clear | Flag one row, set / clear |
|---|---|---|
| Round 46: erased slot per child | 21.7–24.2 / 122.2–122.6 | 10.6–13.1 / 12.4–14.7 |
| Typed children, one slot per row | 19.0–20.8 / 113.2–115.4 | 10.7–14.2 / 8.8–13.9 |
| Compiled SwiftUI | 19.0–20.4 / 118.5–120.8 | 7.8–12.7 / 6.6–15.2 |

The search columns read change / change back: filtering to fewer rows, then inserting them again. Typed children reached the compiled build on both, about 10% under the round 46 shape when filtering and 7% when the rows come back. Flagging one row moved within noise in every shape.
