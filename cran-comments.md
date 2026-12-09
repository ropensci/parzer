## Changes in 0.6.2

* Bug fix: a direction letter E between digits was read as the "e" of a number
  in scientific notation, so parse_lon("74E54") gave NA while "74W54" worked.
  Description and tests cover the fix.

Thank you for your time reviewing this release.

Dr Alban Sagouis
