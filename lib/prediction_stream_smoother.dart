
class PredictionStreamSmoother {
  String _currentOutput = "";
  String _currentLastLetter = "";
  int _frameCounter = 0;
  final int _spaceConfirmFramesNumber = 10;
  final int _confirmLetterFrameNumber = 10;
  
  String addLetterForSmoothing(String label) {    
    if (_currentLastLetter != label) {
      _currentLastLetter = label;
      _frameCounter = 1;
    } else {
      _frameCounter++;
      if (_currentLastLetter == "Nothing" &&
          _frameCounter == _spaceConfirmFramesNumber) {
        if (_currentOutput[_currentOutput.length - 1] != "_") {
          _currentOutput += "_";
        }
        _frameCounter = 0;
      } else if (_currentLastLetter != "Nothing" &&
          _frameCounter == _confirmLetterFrameNumber) {
        _currentOutput += _currentLastLetter;
        _frameCounter = 0;
      }
    } 
    return _currentOutput;
  }
  
  void resetPredictionSmoother() {
    _currentOutput = "";
    _currentLastLetter = "";
    _frameCounter = 0;
  } 
}