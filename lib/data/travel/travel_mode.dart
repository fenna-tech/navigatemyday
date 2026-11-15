/// Travel modalities supported for route eta calculations.
enum TravelMode {
  driving('Driving'),
  walking('Walking'),
  transit('Transit'),
  cycling('Cycling');

  const TravelMode(this.label);

  final String label;
}
