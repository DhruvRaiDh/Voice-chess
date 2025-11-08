
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'dart:developer' as developer;
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_ai/firebase_ai.dart';

// --- Data Models ---
enum PieceType { King, Queen, Rook, Bishop, Knight, Pawn }
enum PieceColor { White, Black }

class ChessPiece {
  final PieceType type;
  final PieceColor color;
  bool hasMoved = false;

  ChessPiece(this.type, this.color);

  @override
  String toString() {
    return '${color.toString().split('.').last} $type';
  }
}

// --- Chess Game Logic ---
class ChessGame {
  late List<List<ChessPiece?>> _board;
  PieceColor _currentTurn = PieceColor.White;

  ChessGame() {
    _resetGame();
  }

  // Getters
  List<List<ChessPiece?>> get board => _board;
  PieceColor get currentTurn => _currentTurn;

  void _resetGame() {
    _board = List.generate(8, (_) => List.filled(8, null));
    for (int i = 0; i < 8; i++) {
      _board[1][i] = ChessPiece(PieceType.Pawn, PieceColor.Black);
      _board[6][i] = ChessPiece(PieceType.Pawn, PieceColor.White);
    }
    _board[0][0] = _board[0][7] = ChessPiece(PieceType.Rook, PieceColor.Black);
    _board[0][1] = _board[0][6] = ChessPiece(PieceType.Knight, PieceColor.Black);
    _board[0][2] = _board[0][5] = ChessPiece(PieceType.Bishop, PieceColor.Black);
    _board[0][3] = ChessPiece(PieceType.Queen, PieceColor.Black);
    _board[0][4] = ChessPiece(PieceType.King, PieceColor.Black);
    _board[7][0] = _board[7][7] = ChessPiece(PieceType.Rook, PieceColor.White);
    _board[7][1] = _board[7][6] = ChessPiece(PieceType.Knight, PieceColor.White);
    _board[7][2] = _board[7][5] = ChessPiece(PieceType.Bishop, PieceColor.White);
    _board[7][3] = ChessPiece(PieceType.Queen, PieceColor.White);
    _board[7][4] = ChessPiece(PieceType.King, PieceColor.White);
    _currentTurn = PieceColor.White;
  }

  String makeMove(String move) {
    move = move.replaceAll(" ", "").toLowerCase();
    if (move.length != 4) {
      return "Invalid move format: $move";
    }

    try {
      int startCol = move.codeUnitAt(0) - 'a'.codeUnitAt(0);
      int startRow = 8 - (move.codeUnitAt(1) - '0'.codeUnitAt(0));
      int endCol = move.codeUnitAt(2) - 'a'.codeUnitAt(0);
      int endRow = 8 - (move.codeUnitAt(3) - '0'.codeUnitAt(0));

      if (!_isValidCoordinate(startRow, startCol) || !_isValidCoordinate(endRow, endCol)) {
        return "Invalid coordinates.";
      }

      final piece = _board[startRow][startCol];
      if (piece == null) return "No piece at the starting square.";
      if (piece.color != _currentTurn) return "It's not your turn.";

      if (_isMoveLegal(piece, startRow, startCol, endRow, endCol)) {
        final capturedPiece = _board[endRow][endCol];
        _board[endRow][endCol] = piece;
        _board[startRow][startCol] = null;
        piece.hasMoved = true;
        _currentTurn = (_currentTurn == PieceColor.White) ? PieceColor.Black : PieceColor.White;
        return capturedPiece != null
            ? "${piece.color.toString().split('.').last} captures ${capturedPiece.type.toString().split('.').last} at ${move.substring(2, 4)}"
            : "${piece.color.toString().split('.').last} moves from ${move.substring(0, 2)} to ${move.substring(2, 4)}";
      } else {
        return "Invalid move for ${piece.type.toString().split('.').last}.";
      }
    } catch (e) {
      return "Error parsing move: $e";
    }
  }
  
  String getBoardStateString() {
      return _board.map((row) {
        return row.map((piece) {
          if (piece == null) return '.';
          switch (piece.type) {
            case PieceType.Pawn: return piece.color == PieceColor.White ? 'P' : 'p';
            case PieceType.Rook: return piece.color == PieceColor.White ? 'R' : 'r';
            case PieceType.Knight: return piece.color == PieceColor.White ? 'N' : 'n';
            case PieceType.Bishop: return piece.color == PieceColor.White ? 'B' : 'b';
            case PieceType.Queen: return piece.color == PieceColor.White ? 'Q' : 'q';
            case PieceType.King: return piece.color == PieceColor.White ? 'K' : 'k';
          }
        }).join(' ');
      }).join('\n');
    }

  bool _isValidCoordinate(int r, int c) => r >= 0 && r < 8 && c >= 0 && c < 8;

  bool _isMoveLegal(ChessPiece p, int sr, int sc, int er, int ec) {
    final dest = _board[er][ec];
    if (dest != null && dest.color == p.color) return false;

    switch (p.type) {
      case PieceType.Pawn: return _isPawnMoveLegal(p, sr, sc, er, ec);
      case PieceType.Rook: return _isSlidingMoveLegal(sr, sc, er, ec, isRook: true);
      case PieceType.Knight: return _isKnightMoveLegal(sr, sc, er, ec);
      case PieceType.Bishop: return _isSlidingMoveLegal(sr, sc, er, ec, isBishop: true);
      case PieceType.Queen: return _isSlidingMoveLegal(sr, sc, er, ec, isRook: true, isBishop: true);
      case PieceType.King: return _isKingMoveLegal(sr, sc, er, ec);
    }
  }

  bool _isPawnMoveLegal(ChessPiece p, int sr, int sc, int er, int ec) {
    final dest = _board[er][ec];
    int dir = (p.color == PieceColor.White) ? -1 : 1;
    if (sc == ec && dest == null) {
      if (sr + dir == er) return true;
      if (!p.hasMoved && sr + 2 * dir == er && _board[sr + dir][sc] == null) return true;
    }
    if ((ec == sc - 1 || ec == sc + 1) && sr + dir == er && dest != null) return true;
    return false;
  }

  bool _isKnightMoveLegal(int sr, int sc, int er, int ec) {
    int rDiff = (sr - er).abs();
    int cDiff = (sc - ec).abs();
    return (rDiff == 2 && cDiff == 1) || (rDiff == 1 && cDiff == 2);
  }

  bool _isKingMoveLegal(int sr, int sc, int er, int ec) {
    return (sr - er).abs() <= 1 && (sc - ec).abs() <= 1;
  }

  bool _isSlidingMoveLegal(int sr, int sc, int er, int ec, {bool isRook = false, bool isBishop = false}) {
    int rDiff = sr - er, cDiff = sc - ec;
    if (!((isRook && (rDiff == 0 || cDiff == 0)) || (isBishop && (rDiff.abs() == cDiff.abs())))) return false;
    int stepR = (rDiff == 0) ? 0 : (rDiff > 0 ? -1 : 1);
    int stepC = (cDiff == 0) ? 0 : (cDiff > 0 ? -1 : 1);
    int currR = sr + stepR, currC = sc + stepC;
    while (currR != er || currC != ec) {
      if (_board[currR][currC] != null) return false;
      currR += stepR; currC += stepC;
    }
    return true;
  }
}

// --- Main App Widget ---
class VoiceChessNavigator extends StatelessWidget {
  const VoiceChessNavigator({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Voice Chess Navigator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF2D2424),
        colorScheme: const ColorScheme.dark().copyWith(secondary: const Color(0xFFB88B4A)),
      ),
      home: const ChessScreen(),
    );
  }
}

// --- Chess Screen Widget ---
class ChessScreen extends StatefulWidget {
  const ChessScreen({super.key});
  @override
  _ChessScreenState createState() => _ChessScreenState();
}

class _ChessScreenState extends State<ChessScreen> {
  late stt.SpeechToText _speech;
  late FlutterTts _flutterTts;
  late final GenerativeModel _generativeModel;
  bool _isListening = false;
  bool _isAiThinking = false;
  final List<String> _gameLog = ["Game started. Your turn (White)."];
  final ChessGame _chessGame = ChessGame();
  String? _selectedSquare;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _flutterTts = FlutterTts();
    _generativeModel = FirebaseVertexAI.instance.generativeModel(model: 'gemini-1.5-flash');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Chess Navigator'), backgroundColor: const Color(0xFF4A3A2A)),
      body: Stack(
        children: [
          Column(
            children: [_buildGameLog(), _buildTurnIndicator(), _buildChessBoardWithLabels()],
          ),
          if (_isAiThinking) _buildThinkingIndicator(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: (_isListening || _isAiThinking) ? null : _listen,
        backgroundColor: (_isListening || _isAiThinking) ? Colors.grey : Theme.of(context).colorScheme.secondary,
        child: Icon(_isListening ? Icons.mic : Icons.mic_none),
      ),
    );
  }

  Widget _buildGameLog() => Expanded(
        flex: 2,
        child: Container(
          color: Colors.black.withOpacity(0.2), margin: const EdgeInsets.all(8.0),
          child: ListView.builder(
            itemCount: _gameLog.length, reverse: true,
            itemBuilder: (c, i) => Padding(padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 8.0), child: Text(_gameLog[i])),
          ),
        ),
      );

  Widget _buildTurnIndicator() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Text(
          _chessGame.currentTurn == PieceColor.White ? "Your Turn (White)" : "AI's Turn (Black)",
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      );

  Widget _buildChessBoardWithLabels() => Expanded(
        flex: 6,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: List.generate(8, (i) => _buildLabel(String.fromCharCode('a'.codeUnitAt(0) + i)))),
            Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [ _buildRankLabels(), Expanded(child: _buildChessBoard()), _buildRankLabels() ])),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: List.generate(8, (i) => _buildLabel(String.fromCharCode('a'.codeUnitAt(0) + i)))),
          ],
        ),
      );

  Widget _buildRankLabels() => Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: List.generate(8, (i) => _buildLabel((8 - i).toString())));

  Widget _buildLabel(String l) => SizedBox(width: 40, height: 40, child: Center(child: Text(l, style: const TextStyle(fontWeight: FontWeight.bold))));

  Widget _buildChessBoard() => AspectRatio(
        aspectRatio: 1.0,
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
          itemCount: 64,
          itemBuilder: (context, index) {
            int r = index ~/ 8, c = index % 8;
            String alg = "${String.fromCharCode('a'.codeUnitAt(0) + c)}${8 - r}";
            final p = _chessGame.board[r][c];
            return GestureDetector(
              onTap: () => _onSquareTapped(r, c),
              child: Container(
                decoration: BoxDecoration(
                  color: (r + c) % 2 == 0 ? const Color(0xFFE3C16F) : const Color(0xFFB88B4A),
                  border: _selectedSquare == alg ? Border.all(color: Colors.green, width: 3) : null,
                ),
                child: p != null ? Center(child: Text(_getUnicodePiece(p), style: TextStyle(fontSize: 36, color: p.color == PieceColor.White ? Colors.white : Colors.black))) : null,
              ),
            );
          },
        ),
      );

  Widget _buildThinkingIndicator() => Container(
        color: Colors.black.withOpacity(0.5),
        child: const Center(child: CircularProgressIndicator()),
      );

  void _onSquareTapped(int row, int col) {
    if (_chessGame.currentTurn != PieceColor.White) return;
    String algebraic = "${String.fromCharCode('a'.codeUnitAt(0) + col)}${8 - row}";
    if (_selectedSquare == null) {
      final piece = _chessGame.board[row][col];
      if (piece != null && piece.color == _chessGame.currentTurn) {
        setState(() => _selectedSquare = algebraic);
        _speak("Selected $algebraic");
      }
    } else {
      String move = "$_selectedSquare$algebraic";
      setState(() => _selectedSquare = null);
      _processMove(move);
    }
  }

  void _listen() async {
    if (await Permission.microphone.request().isGranted) {
      try {
        bool available = await _speech.initialize(onStatus: (s) => developer.log(s), onError: (e) => developer.log(e.errorMsg));
        if (available) {
          setState(() => _isListening = true);
          _speech.listen(
            onResult: (val) {
              if (val.hasConfidenceRating && val.confidence > 0 && val.finalResult) {
                _handleSpokenText(val.recognizedWords);
              }
            },
            listenFor: const Duration(seconds: 5),
          );
        } else { _speak("Speech recognition not available."); }
      } catch (e) { developer.log("Speech init error: $e");
      } finally { setState(() => _isListening = false); }
    } else { _speak("Microphone permission is required."); }
  }

  Future<void> _handleSpokenText(String spokenText) async {
    setState(() { _isAiThinking = true; _isListening = false; });
    _speak("Got it. Analyzing your move: $spokenText");

    try {
      final prompt = [Content.text('You are a chess expert. A user has spoken a command. Interpret it and provide the move in standard algebraic notation (e.g., e2e4). The user said: "$spokenText". Respond with only the 4-character move.')];
      final response = await _generativeModel.generateContent(prompt);
      final move = response.text?.trim().replaceAll(RegExp(r'[^a-h1-8]'), '') ?? '';

      if (move.length == 4) {
        _processMove(move);
      } else {
        _speak("I couldn't determine a valid move from '$spokenText'. Please try again.");
      }
    } catch (e) {
      _speak("I had trouble understanding. Please try again.");
    } finally {
      setState(() => _isAiThinking = false);
    }
  }

  void _processMove(String move) {
    final playerColor = _chessGame.currentTurn;
    final result = _chessGame.makeMove(move);

    setState(() => _gameLog.insert(0, "${playerColor.name}: $result"));
    _speak(result);

    if ((result.contains("moves") || result.contains("captures")) && _chessGame.currentTurn == PieceColor.Black) {
      Future.delayed(const Duration(seconds: 1), _makeAiMove);
    }
  }

  Future<void> _makeAiMove() async {
    setState(() => _isAiThinking = true);
    _speak("My turn. I am thinking.");

    try {
      final boardState = _chessGame.getBoardStateString();
      final gameHistory = _gameLog.join('\n');
      final prompt = [Content.text('You are a chess grandmaster playing as Black. It is your turn. Analyze the board and game history to find the best move. Provide your move in standard algebraic notation (e.g., e7e5). Respond with only the 4-character move.\n\nBoard:\n$boardState\n\nHistory:\n$gameHistory\n\nYour move (Black):')];
      
      final response = await _generativeModel.generateContent(prompt);
      final aiMove = response.text?.trim() ?? '';

      if (aiMove.length == 4) {
        _processMove(aiMove);
      } else {
        _speak("I am having trouble making a move. You can go again.");
      }
    } catch (e) {
      _speak("I encountered an error. It's your turn.");
    } finally {
      setState(() => _isAiThinking = false);
    }
  }

  Future<void> _speak(String text) async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.speak(text);
  }

  String _getUnicodePiece(ChessPiece p) {
    switch (p.type) {
      case PieceType.King: return p.color == PieceColor.White ? '♔' : '♚';
      case PieceType.Queen: return p.color == PieceColor.White ? '♕' : '♛';
      case PieceType.Rook: return p.color == PieceColor.White ? '♖' : '♜';
      case PieceType.Bishop: return p.color == PieceColor.White ? '♗' : '♝';
      case PieceType.Knight: return p.color == PieceColor.White ? '♘' : '♞';
      case PieceType.Pawn: return p.color == PieceColor.White ? '♙' : '♟';
    }
  }
}
