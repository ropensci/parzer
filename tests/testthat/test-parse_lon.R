# parse_lon

test_that("parse_lon works", {
  aa <- parse_lon("45W54.2356")

  expect_type(aa, "double")
  expect_equal(round(aa), -46)
  expect_match(strsplit(as.character(aa), "\\.")[[1]][2], "903")
})

test_lons <- c(
  "-74.6411133",
  "74.6411133° W",
  "74° 38´ 28.008\" W",
  "-74° 38.4668’",
  "W74°38’28.008\"",
  "74°38’28.008\"W",
  "-74 38 28.008",
  "-74.6411133",
  "-74.6411133°",
  "74.6411133W",
  "74°38’28.008\"W",
  "W 74 38.4668",
  "74:38:28W",
  "74:38:28.008W",
  "74°38’28\"W",
  "-74°38’28\"",
  "74d 38’ 28\" W",
  "74.6411133W",
  "-74° 38.4668",
  "74-38-28W",
  "74_38_28W"
)

test_that("parse_lon works: run through test_lons", {
  for (i in seq_along(test_lons)) {
    expect_equal(round(parse_lon(test_lons[i]), 5), -74.64111)
  }
})

test_that("parse_lon works with cardinal letters among the numbers", {
  expect_equal(
    parse_lon(c("74W30'45\"", "74E30'45\"")),
    c(-74.5125, 74.5125)
  )
  expect_equal(
    parse_lon(c("74  E30'45\"", "74E   30'45\"")),
    c(74.5125, 74.5125)
  )
})

test_that("parse_lon - fails well", {
  expect_error(parse_lon(), "argument \"lon\" is missing")
  expect_error(parse_lon(mtcars), "lon must be of class")
  expect_error(parse_lon("", 5), "format must be of class character")
})

# invalid formats
invalid_formats <- c(
  "blablabla",
  "5 Fantasy street 12",
  "-40.1X, 74",
  "-40.1 X, 74",
  "-40.1, 74X",
  "-40.1, 74 X",
  "1 2 3 4 5 6 7 8",
  "1 2 3 4 5 6 7",
  "1 2 3 4 5",
  "1 2 3 4",
  "40.1° SS",
  "60.1° NN",
  "60.1° N",
  "60.1° S",
  "N60.1",
  "S60.1",
  "-45.23232e24",
  # "-40.4183318, 12.345, 74.6411133"
  "400",
  "-200",
  "400E",
  "200W",
  "400E45",
  "200W45"
)

# res column should all give NaN
test_that("parse_lon works: invalid formats fail as expected", {
  for (i in seq_along(invalid_formats)) {
    expect_warning({
      aa <- parse_lon(invalid_formats[i])
    })
    expect_type(aa, "double")
    expect_identical(aa, NA_real_)
  }
})

test_that("parse_lon with >3 numeric tokens emits only the format warning", {
  # Mirror of the parse_lat equivalent: ensure the if-else-if chain prevents
  # a spurious range warning from firing after the "invalid format" warning.
  warns <- character(0)
  withCallingHandlers(
    parse_lon("40 25 6 7"),
    warning = function(w) {
      warns <<- c(warns, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  expect_length(warns, 1)
  expect_match(warns, "invalid format, more than 3 numeric slots")
})

test_that("parse_lon correctly processes NA values", {
  expect_equal(
    suppressWarnings(
      parse_lon(c("S60.1", NA, NA_character_, "12' 30'"))
    ),
    c(NA_real_, NA_real_, NA_real_, 12.5)
  )
})

test_that("parse_lon reads with format when it is given", {
  # the full set of cases is in test-format.R
  expect_equal(parse_lon("074W", format = "DDDH"), -74)
  expect_error(parse_lon("74E", format = "dms"), "invalid format \"dms\"")
})

test_that("parse_lon: E between digits is the direction letter, like W", {
  expect_no_warning(res <- parse_lon(lon = c("74W54", "74E54")))
  expect_equal(res, c(-74.9, 74.9))
  expect_no_warning(res <- parse_lon(lon = c("74W54.5", "74E54.5")))
  expect_equal(res, c(-1, 1) * (74 + 54.5 / 60))
  expect_no_warning(res <- parse_lon(lon = c("74W30'45\"", "74E30'45\"")))
  expect_equal(res, c(-1, 1) * 74.5125)
  expect_no_warning(res <- parse_lon(lon = c("74W 54", "74e54", "074E54")))
  expect_equal(res, c(-74.9, 74.9, 74.9))
  # the other functions read it the same way
  expect_equal(parse_parts_lon(str = "74E54")[["deg"]], 74)
  expect_equal(parse_parts_lon(str = "74W54")[["deg"]], -74)
  expect_equal(parse_parts_lon(str = "74E54")[["min"]], 54)
  expect_equal(parse_lon_lat(lon = "74E54", lat = "10")[["lon"]], 74.9)
  expect_equal(parse_lon_lat(lon = "74W54", lat = "10")[["lon"]], -74.9)
})

test_that("parse_lon: packed digits with E hint at format, like W", {
  res_e <- collect_warnings(parse_lon(lon = "74E5423"))
  res_w <- collect_warnings(parse_lon(lon = "74W5423"))
  expect_identical(res_e[["value"]], NA_real_)
  expect_length(res_e[["warnings"]], 1L)
  expect_match(res_e[["warnings"]], "not within 0/60 range, got: 74e5423")
  expect_match(res_e[["warnings"]], "try the format argument")
  expect_no_match(res_e[["warnings"]], "invalid characters")
  # same message as W, except for the letter
  expect_identical(
    sub(
      pattern = "74e5423",
      replacement = "74w5423",
      x = res_e[["warnings"]],
      fixed = TRUE
    ),
    res_w[["warnings"]]
  )
  expect_equal(
    parse_lon(lon = "74E5423", format = "DDHMMSS"),
    74 + 54 / 60 + 23 / 3600
  )
  expect_equal(
    parse_lon(lon = "74W5423", format = "DDHMMSS"),
    -(74 + 54 / 60 + 23 / 3600)
  )
  expect_equal(parse_lon(lon = "74E54", format = "DDHMM"), 74.9)
})

test_that("parse_lat: E is not a latitude letter, with or without digits around", {
  expect_warning(
    res <- parse_lat(lat = "74E54"),
    "invalid direction letter, got: 74e54"
  )
  expect_true(is.na(res))
  expect_warning(
    res <- parse_parts_lat(str = "74E54"),
    "invalid direction letter, got: 74e54"
  )
  expect_true(all(is.na(res)))
})

test_that("parse_lon: packed digits get a hint to format", {
  for (x in c("2343 56E", "0002741W", "174 3075")) {
    res <- collect_warnings(parse_lon(x))
    expect_identical(res[["value"]], NA_real_, label = x)
    expect_length(res[["warnings"]], 1L)
    expect_match(res[["warnings"]], "may be packed together", label = x)
  }
  # fewer than 4 digits, or digits after the decimal point: no hint
  for (x in c("400", "400.12345", "45 75")) {
    res <- collect_warnings(parse_lon(x))
    expect_length(res[["warnings"]], 1L)
    expect_no_match(res[["warnings"]], "packed", label = x)
  }
})

test_that("parse_lon accepts numeric and integer inputs", {
  # scrub() coerces numeric/integer to character internally
  expect_equal(parse_lon(74.5), 74.5)
  expect_equal(parse_lon(180L), 180)
  expect_equal(parse_lon(-74.5), -74.5)
  # vector: 355:360 valid (<=360), 361:365 out of range -> NA_real_
  result <- suppressWarnings(parse_lon(355:365))
  expect_equal(result[1:6], as.double(355:360))
  expect_true(all(is.na(result[7:11])))
})

test_that("parse_lon: minutes and seconds >= 60 give NA with a warning", {
  expect_warning(
    res <- parse_lon("10°30,12345"),
    "minutes or seconds not within 0/60"
  )
  expect_true(is.na(res))
  expect_warning(
    res <- parse_lon("100°75'"),
    "minutes or seconds not within 0/60"
  )
  expect_true(is.na(res))
  expect_equal(parse_lon("10°59'59.9\""), 10 + 59 / 60 + 59.9 / 3600)
})

test_that("parse_lon: 0/60 boundaries, negative and decimal slots", {
  expect_warning(res <- parse_lon("10 60"), "not within 0/60")
  expect_true(is.na(res))
  expect_equal(parse_lon("10 59.999"), 10 + 59.999 / 60)
  expect_warning(res <- parse_lon("10 -30"), "not within 0/60")
  expect_true(is.na(res))
  expect_warning(res <- parse_lon("10 30 -15"), "not within 0/60")
  expect_true(is.na(res))
  expect_warning(res <- parse_lon("45.5 30"), "only the last")
  expect_true(is.na(res))
  expect_warning(res <- parse_lon("10 30.5 20"), "only the last")
  expect_true(is.na(res))
  expect_equal(parse_lon("10 30.5"), 10 + 30.5 / 60)
})

test_that("parse_lon: range warning shows the input", {
  expect_warning(parse_lon("10°30,12345"), "10.30.12345")
})

test_that("parse_parts_lon() and parse_hemisphere() reject minutes >= 60", {
  expect_warning(res <- parse_parts_lon("10 75"), "not within 0/60")
  expect_true(is.na(res[[1]]))
  expect_warning(
    parse_hemisphere("10 75", "10 30"),
    "not within 0/60"
  )
})

test_that("parse_lon/parse_lat: exponents, repeated directions and signs", {
  # an "e" is never an exponent: it is the direction letter E
  expect_equal(parse_lon("45e2"), 45 + 2 / 60)
  expect_warning(
    res <- parse_lon("-45.23232e24"),
    "minus sign and direction letter disagree"
  )
  expect_true(is.na(res))
  expect_warning(
    res <- parse_lon("45.5e2"),
    "only the last of degrees, minutes, seconds can be decimal"
  )
  expect_true(is.na(res))
  expect_warning(res <- parse_lon("74ew"), "invalid cardinal direction")
  expect_true(is.na(res))
  expect_warning(res <- parse_lat("40ns"), "invalid cardinal direction")
  expect_true(is.na(res))
  expect_equal(parse_lon("74 W"), -74)
  expect_equal(parse_lat("40 s"), -40)
  expect_equal(parse_lat("-40.5"), -40.5)
})

test_that("parse_lon and parse_lat: every minus-like character is a minus sign", {
  minus <- c(
    "\u2010",
    "\u2011",
    "\u2012",
    "\u2013",
    "\u2014",
    "\u2212",
    "\u207B",
    "\uFE63",
    "\uFF0D"
  )
  for (m in minus) {
    label <- sprintf("U+%04X", utf8ToInt(m))
    expect_no_warning(res <- parse_lon(lon = paste0(m, c("45", " 45.5"))))
    expect_equal(res, c(-45, -45.5), label = label)
    expect_equal(parse_lat(lat = paste0(m, "45")), -45, label = label)
    expect_equal(
      parse_lon(lon = paste0(m, "0743056"), format = "DDDMMSS"),
      -(74 + 30 / 60 + 56 / 3600),
      label = label
    )
    expect_equal(
      parse_lat(lat = paste0(m, "4530"), format = "DDMM"),
      -45.5,
      label = label
    )
    expect_equal(
      parse_llstr(str = paste0(m, "45, 74"))[["lat"]],
      -45,
      label = label
    )
    # the sign and the letter still must agree
    expect_warning(
      res <- parse_lon(lon = paste0(m, "45E")),
      "minus sign and direction letter disagree",
      label = label
    )
    expect_true(is.na(res), label = label)
  }
})

test_that("parse_lon and parse_lat: full-width ASCII is read as ASCII", {
  # before, the full-width letter, dot and digits were ignored silently
  expect_no_warning(
    res <- parse_lon(lon = c("45\uFF37", "45\uFF25", "W\uFF14\uFF15"))
  )
  expect_equal(res, c(-45, 45, -45))
  expect_equal(parse_lon(lon = "45\uFF0E5"), 45.5)
  expect_equal(parse_lon(lon = "\uFF14\uFF15\uFF0E\uFF15\uFF37"), -45.5)
  expect_equal(
    parse_lat(lat = c("\uFF3345", "45\uFF2E", "\uFF0D45")),
    c(-45, 45, -45)
  )
  expect_equal(
    parse_llstr(
      str = "\uFF2E\uFF14\uFF0E\uFF19\uFF11\uFF19\uFF16\uFF0C \uFF25101.347"
    ),
    data.frame(lat = 4.9196, lon = 101.347)
  )
  # other non-ASCII characters are still separators
  expect_equal(parse_lon(lon = "45\u00BD"), 45)
})

test_that("parse_lon gives NA without a warning for NA input", {
  expect_no_warning(res <- parse_lon(NA_character_))
  expect_identical(res, NA_real_)
  expect_no_warning(res <- parse_lon(c("74", NA_character_, "-74")))
  expect_equal(res, c(74, NA, -74))
  expect_no_warning(res <- parse_lon(c(74.5, NA_real_, NaN)))
  expect_equal(res, c(74.5, NA, NA))
  expect_no_warning(res <- parse_lon(NA_integer_))
  expect_identical(res, NA_real_)
})

test_that("parse_lon reads a Unicode minus sign and dashes as a minus sign", {
  expect_equal(parse_lon("−120.5"), -120.5)
  expect_equal(parse_lon("–120.5"), -120.5)
  expect_equal(parse_lon("—120.5"), -120.5)
  expect_equal(parse_lon("−74°38'28\""), -(74 + 38 / 60 + 28 / 3600))
  expect_equal(parse_lon("74−38−28W"), -(74 + 38 / 60 + 28 / 3600))
})

test_that("parse_lon rejects a number with two decimal points", {
  expect_warning(res <- parse_lon("74.6.4W"), "invalid number, got: 74.6.4")
  expect_identical(res, NA_real_)
  expect_warning(res <- parse_lon("1.2.3"), "invalid number")
  expect_identical(res, NA_real_)
  expect_warning(res <- parse_lon("74 38.5.5"), "invalid number")
  expect_identical(res, NA_real_)
  expect_equal(parse_lon("74."), 74)
  expect_equal(parse_lon("-.5"), -0.5)
})

test_that("parse_lon keeps accepting d after degrees and rejects other letters", {
  expect_equal(parse_lon("74d 38' 28\" W"), -(74 + 38 / 60 + 28 / 3600))
  expect_equal(parse_lon("74D 38' 28\" W"), -(74 + 38 / 60 + 28 / 3600))
  expect_equal(parse_lon("74W"), -74)
  expect_warning(res <- parse_lon("74X 38"), "invalid direction letter")
  expect_identical(res, NA_real_)
  expect_warning(res <- parse_lon("74 N"), "invalid direction letter")
  expect_identical(res, NA_real_)
})

test_that("parse_lon: a minus sign that disagrees with the letter gives NA", {
  expect_warning(
    res <- parse_lon("E -120"),
    "minus sign and direction letter disagree, got: e -120"
  )
  expect_identical(res, NA_real_)
  expect_warning(res <- parse_lon("-120E"), "disagree")
  expect_identical(res, NA_real_)
  expect_warning(res <- parse_lon("E-120"), "disagree")
  expect_identical(res, NA_real_)
  expect_warning(res <- parse_lon("E - 120"), "disagree")
  expect_identical(res, NA_real_)
  expect_warning(res <- parse_lon("E \u2212 120"), "disagree")
  expect_identical(res, NA_real_)
  expect_equal(parse_lon("W -120"), -120)
  expect_equal(parse_lon("W - 120"), -120)
  expect_equal(parse_lon("\t- 120.5"), -120.5)
  expect_equal(parse_lon("(- 120.5)"), -120.5)
  expect_equal(parse_lon("-120W"), -120)
  expect_equal(parse_lon("W-120-30"), -120.5)
  expect_equal(parse_lon("-120"), -120)
  expect_equal(parse_lon("E 120"), 120)
  # the disagreement check runs before the range check
  expect_warning(res <- parse_lon("E -400"), "disagree")
  expect_identical(res, NA_real_)
})

test_that("parse_lon: d and g degree marks are accepted in either case", {
  expect_equal(parse_lon("74D 38' 28\" W"), -(74 + 38 / 60 + 28 / 3600))
  expect_equal(parse_lon("74G 38' 28\" W"), -(74 + 38 / 60 + 28 / 3600))
  expect_warning(res <- pz_parse_lon("74d 38"), "invalid direction letter")
  expect_identical(res, NA_real_)
})

test_that("parse_lon: a minus sign separated from the digits", {
  expect_equal(
    parse_lon(c("– 120", "—  120", "-  120", "\n- 120", "- -120", "(-120)")),
    rep(-120, times = 6)
  )
  expect_warning(
    res <- parse_lon(c("- 120", "E - 120", NA, "120", "W - 120", "E 120")),
    "disagree"
  )
  expect_equal(res, c(-120, NA, NA, 120, -120, 120))
  expect_equal(parse_lon(-120.5), -120.5)
  expect_equal(parse_lon("- 120 30 15"), -(120 + 30 / 60 + 15 / 3600))
  expect_equal(parse_lon("- 0"), 0)
  expect_warning(res <- parse_lon("- 120 E"), "disagree")
  expect_identical(res, NA_real_)
  expect_equal(parse_lon("- 120 W"), -120)
  expect_warning(res <- parse_lon("E- 120"), "disagree")
  expect_identical(res, NA_real_)
  expect_equal(
    parse_lon(c("120 - 30", "120-30", "120 - 30 - 15")),
    c(120.5, 120.5, 120 + 30 / 60 + 15 / 3600)
  )
  expect_equal(parse_lon(c("-120-30", "- 120 - 30")), c(-120.5, -120.5))
  expect_warning(res <- parse_lon("--120"), "invalid number")
  expect_identical(res, NA_real_)
  expect_warning(res <- parse_lon("-"), "no digits")
  expect_identical(res, NA_real_)
  # the range check still applies to a spaced sign
  expect_warning(res <- parse_lon("- 181"), "not within -180/360 range")
  expect_identical(res, NA_real_)
})
