#include <Rcpp.h>
#include <algorithm>

// Same as regex_replace(x, "^ +| +$|( ) +", "$1"): drop leading and trailing
// spaces, collapse runs of spaces to one.
static std::string squish_spaces(const std::string& x) {
  std::string out;
  bool gap = false;
  for (char c : x) {
    if (c == ' ') {
      gap = true;
      continue;
    }
    if (gap && !out.empty()) out += ' ';
    gap = false;
    out += c;
  }
  return out;
}

// No comma, no semicolon, and exactly two direction letters (N, S, E, W):
// cut at the space next to them. Both letters in front of their numbers,
// "N 4.9196 E 101.347", cut before the second letter; both behind,
// "4.9196 N 101.347 E", cut after the first one. Any other layout is not cut:
// "N4.9196E101.347" has no space at the letters, "N 4.9196 101.347 E" mixes
// the two styles. `cut` is the position of the space.
static bool cut_at_letters(const std::string& x, std::size_t& cut) {
  const char* letters = "NSEWnsew";
  const std::size_t first = x.find_first_of(letters);
  if (first == std::string::npos) return false;
  const std::size_t second = x.find_first_of(letters, first + 1);
  if (second == std::string::npos ||
      x.find_first_of(letters, second + 1) != std::string::npos) {
    return false;
  }
  const std::size_t last = x.size() - 1;
  if (first == 0 && second < last && x[second - 1] == ' ') {
    cut = second - 1;
    return true;
  }
  if (second == last && first > 0 && x[first + 1] == ' ') {
    cut = first + 1;
    return true;
  }
  return false;
}

// [[Rcpp::export]]
std::vector<std::string> pz_split_llstr_string (std::string x) {
  x = squish_spaces(x);

  int nbCommas = std::count(x.begin(), x.end(), ',');
  int nbSpaces = std::count(x.begin(), x.end(), ' ');
  int nbSC = std::count(x.begin(), x.end(), ';');

  // One comma, or one space and no comma, cuts the string in two. A lone
  // dot never does: "45.74" is one number, not two coordinates.
  char sep;
  std::size_t cut;
  if (nbCommas == 1) {
    sep = ',';
  } else if (nbCommas == 0 && nbSpaces == 1 && nbSC == 0) {
    sep = ' ';
  } else if (nbSC == 1) {
    sep = ';';
  } else if (nbCommas == 0 && nbSC == 0 && cut_at_letters(x, cut)) {
    return {x.substr(0, cut), x.substr(cut + 1)};
  } else {
    return {"NA_STRING", "NA_STRING"};
  }
  // Split at the only `sep`. Same as the old regexes "sep.*$" and "^.*sep":
  // "." does not match a line break, so a line break on one side leaves that
  // side's part as the whole string.
  std::size_t i = x.find(sep);
  bool break_before = x.find_first_of("\n\r") < i;
  bool break_after = x.find_first_of("\n\r", i + 1) != std::string::npos;
  return {break_after ? x : x.substr(0, i), break_before ? x : x.substr(i + 1)};
}



//’ Splits Latitude and Longitude from multiple strings in character a vector
//’
//’ @param x input character vector
//’ @return data.frame with Latitude and Longitude split in 2 columns.
// [[Rcpp::export]]
Rcpp::DataFrame pz_split_llstr (std::vector<std::string> x) {

  // Rcpp::StringMatrix stringmat(x.size(), 2);
  // Rcpp::StringMatrix::Column lon = stringmat( Rcpp::_, 1);
  // Rcpp::StringMatrix::Column lat = stringmat( Rcpp::_, 0);

  std::vector<std::string> lat(x.size());
  std::vector<std::string> lon(x.size());

  for(int i=0; i < x.size(); i++) {
    std::vector<std::string> temp = pz_split_llstr_string (x[i]);

    lon[i] = temp[1];
    lat[i] = temp[0];

  }
  Rcpp::DataFrame stringdf = Rcpp::DataFrame::create( Rcpp::Named("lon") = lon,
                                                      Rcpp::Named("lat") = lat,
                                                      Rcpp::Named("stringsAsFactors") = false);
  return stringdf;
}

