
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'dart:developer' as developer;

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
    return '$color $type';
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
    // Pawns
    for (int i = 0; i < 8; i++) {
      _board[1][i] = ChessPiece(PieceType.Pawn, PieceColor.Black);
      _board[6][i] = ChessPiece(PieceType.Pawn, PieceColor.White);
    }
    // Rooks, Knights, Bishops for Black
    _board[0][0] = _board[0][7] = ChessPiece(PieceType.Rook, PieceColor.Black);
    _board[0][1] = _board[0][6] = ChessPiece(PieceType.Knight, PieceColor.Black);
    _board[0][2] = _board[0][5] = ChessPiece(PieceType.Bishop, PieceColor.Black);
    // Royalty for Black
    _board[0][3] = ChessPiece(PieceType.Queen, PieceColor.Black);
    _board[0][4] = ChessPiece(PieceType.King, PieceColor.Black);
    // Rooks, Knights, Bishops for White
    _board[7][0] = _board[7][7] = ChessPiece(PieceType.Rook, PieceColor.White);
    _board[7][1] = _board[7][6] = ChessPiece(PieceType.Knight, PieceColor.White);
    _board[7][2] = _board[7][5] = ChessPiece(PieceType.Bishop, PieceColor.White);
    // Royalty for White
    _board[7][3] = ChessPiece(PieceType.Queen, PieceColor.White);
    _board[7][4] = ChessPiece(PieceType.King, PieceColor.White);

    _currentTurn = PieceColor.White;
  }

  String makeMove(String move) {
    move = move.replaceAll(" ", "").toLowerCase();
    if (move.length != 4) {
      return "Invalid move format. Use algebraic notation (e.g., e2e4).";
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
      if (piece == null) {
        return "No piece at the starting square.";
      }
      if (piece.color != _currentTurn) {
        return "It's not your turn.";
      }

      if (_isMoveLegal(piece, startRow, startCol, endRow, endCol)) {
        final capturedPiece = _board[endRow][endCol];
        _board[endRow][endCol] = piece;
        _board[startRow][startCol] = null;
        piece.hasMoved = true;
        _currentTurn = (_currentTurn == PieceColor.White) ? PieceColor.Black : PieceColor.White;
        String message = capturedPiece != null 
            ? "${piece.color.toString().split('.').last} captures ${capturedPiece.type.toString().split('.').last} at ${move.substring(2, 4)}"
            : "${piece.color.toString().split('.').last} moves ${piece.type.toString().split('.').last} from ${move.substring(0, 2)} to ${move.substring(2, 4)}";
        return message;
      } else {
        return "Invalid move for ${piece.type.toString().split('.').last}.";
      }
    } catch (e) {
      return "Error parsing move: $e";
    }
  }

  bool _isValidCoordinate(int row, int col) {
    return row >= 0 && row < 8 && col >= 0 && col < 8;
  }

  bool _isMoveLegal(ChessPiece piece, int startRow, int startCol, int endRow, int endCol) {
    final destPiece = _board[endRow][endCol];
    if (destPiece != null && destPiece.color == piece.color) {
      return false; // Cannot capture own piece
    }

    switch (piece.type) {
      case PieceType.Pawn:
        return _isPawnMoveLegal(piece, startRow, startCol, endRow, endCol);
      case PieceType.Rook:
        return _isSlidingMoveLegal(startRow, startCol, endRow, endCol, isRook: true);
      case PieceType.Knight:
        return _isKnightMoveLegal(startRow, startCol, endRow, endCol);
      case PieceType.Bishop:
        return _isSlidingMoveLegal(startRow, startCol, endRow, endCol, isBishop: true);
      case PieceType.Queen:
        return _isSlidingMoveLegal(startRow, startCol, endRow, endCol, isRook: true, isBishop: true);
      case PieceType.King:
        return _isKingMoveLegal(startRow, startCol, endRow, endCol);
    }
  }
  
  bool _isPawnMoveLegal(ChessPiece piece, int startRow, int startCol, int endRow, int endCol) {
      final destPiece = _board[endRow][endCol];
      int direction = (piece.color == PieceColor.White) ? -1 : 1;

      // Forward move
      if (startCol == endCol && destPiece == null) {
          // One step forward
          if (startRow + direction == endRow) return true;
          // Two steps from start
          if (!piece.hasMoved && startRow + 2 * direction == endRow && _board[startRow + direction][startCol] == null) {
              return true;
          }
      }
      // Capture move
      if ((endCol == startCol - 1 || endCol == startCol + 1) && startRow + direction == endRow && destPiece != null) {
          return true;
      }
      return false;
  }
  
  bool _isKnightMoveLegal(int startRow, int startCol, int endRow, int endCol) {
      int rowDiff = (startRow - endRow).abs();
      int colDiff = (startCol - endCol).abs();
      return (rowDiff == 2 && colDiff == 1) || (rowDiff == 1 && colDiff == 2);
  }

  bool _isKingMoveLegal(int startRow, int startCol, int endRow, int endCol) {
      int rowDiff = (startRow - endRow).abs();
      int colDiff = (startCol - endCol).abs();
      return rowDiff <= 1 && colDiff <= 1;
  }

  bool _isSlidingMoveLegal(int startRow, int startCol, int endRow, int endCol, {bool isRook = false, bool isBishop = false}) {
      int rowDiff = startRow - endRow;
      int colDiff = startCol - endCol;

      bool isStraight = (rowDiff == 0 || colDiff == 0);
      bool isDiagonal = (rowDiff.abs() == colDiff.abs());

      if ((isRook && isStraight) || (isBishop && isDiagonal)) {
          int stepRow = (rowDiff == 0) ? 0 : (rowDiff > 0 ? -1 : 1);
          int stepCol = (colDiff == 0) ? 0 : (colDiff > 0 ? -1 : 1);

          int currentRow = startRow + stepRow;
          int currentCol = startCol + stepCol;

          while (currentRow != endRow || currentCol != endCol) {
              if (_board[currentRow][currentCol] != null) return false; // Path is blocked
              currentRow += stepRow;
              currentCol += stepCol;
          }
          return true;
      }
      return false;
  }
}

// --- Main App Widget ---
class VoiceChessNavigator extends StatelessWidget {
  const VoiceChessNavigator({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Voice Chess Navigator',
      theme: ThemeData.dark().copyWith(
        primaryColor: const Color(0xFF4A3A2A),
        scaffoldBackgroundColor: const Color(0xFF2D2424),
        colorScheme: const ColorScheme.dark().copyWith(
          secondary: const Color(0xFFB88B4A),
        ),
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
  bool _isListening = false;
  final TextEditingController _moveController = TextEditingController();
  final List<String> _gameLog = ["Game started. White's turn."];
  final ChessGame _chessGame = ChessGame();
  String? _selectedSquare;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _flutterTts = FlutterTts();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Chess Navigator'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
      body: Column(
        children: [
          _buildGameLog(),
          _buildTurnIndicator(),
          _buildChessBoardWithLabels(),
          _buildInputPanel(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _listen,
        backgroundColor: Theme.of(context).colorScheme.secondary,
        child: Icon(_isListening ? Icons.mic : Icons.mic_none),
      ),
    );
  }

  Widget _buildGameLog() { 
      return Expanded(
      flex: 2,
      child: Container(
        color: Colors.black.withOpacity(0.2),
        margin: const EdgeInsets.all(8.0),
        child: ListView.builder(
          itemCount: _gameLog.length,
          reverse: true,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0, horizontal: 8.0),
            child: Text(_gameLog[index]),
          ),
        ),
      ),
    );
  }

  Widget _buildTurnIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        '${_chessGame.currentTurn.toString().split('.').last} to Move',
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildChessBoardWithLabels() {
    return Expanded(
      flex: 6,
      child: Column(
        children: [
          Row(
            children: List.generate(8, (index) => _buildLabel(String.fromCharCode('a'.codeUnitAt(0) + index))),
          ),
          Expanded(
            child: Row(
              children: [
                Column(
                  children: List.generate(8, (index) => _buildLabel((8 - index).toString())),
                ),
                Expanded(child: _buildChessBoard()),
                Column(
                  children: List.generate(8, (index) => _buildLabel((8 - index).toString())),
                ),
              ],
            ),
          ),
          Row(
            children: List.generate(8, (index) => _buildLabel(String.fromCharCode('a'.codeUnitAt(0) + index))),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildChessBoard() {
    return AspectRatio(
      aspectRatio: 1.0,
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
        itemBuilder: (context, index) {
          int row = index ~/ 8;
          int col = index % 8;
          String algebraic = "${String.fromCharCode('a'.codeUnitAt(0) + col)}${8 - row}";
          bool isWhiteSquare = (row + col) % 2 == 0;
          final piece = _chessGame.board[row][col];
          bool isSelected = _selectedSquare == algebraic;

          return GestureDetector(
            onTap: () => _onSquareTapped(row, col),
            child: Container(
              decoration: BoxDecoration(
                color: isWhiteSquare ? const Color(0xFFE3C16F) : const Color(0xFFB88B4A),
                border: isSelected ? Border.all(color: Colors.green, width: 3) : null,
              ),
              child: Center(
                child: piece != null
                    ? Text(
                        _getUnicodePiece(piece),
                        style: TextStyle(
                          fontSize: 36,
                          color: piece.color == PieceColor.White ? Colors.white : Colors.black,
                        ),
                      )
                    : null,
              ),
            ),
          );
        },
        itemCount: 64,
      ),
    );
  }
  
  Widget _buildInputPanel() { 
      return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _moveController,
              decoration: const InputDecoration(
                hintText: 'e.g., e2e4',
                border: OutlineInputBorder(),
              ),
              onSubmitted: _handleTextInput,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send),
            onPressed: () => _handleTextInput(_moveController.text),
          ),
        ],
      ),
    );
  }

  void _onSquareTapped(int row, int col) {
      String algebraic = "${String.fromCharCode('a'.codeUnitAt(0) + col)}${8 - row}";
      if (_selectedSquare == null) {
          final piece = _chessGame.board[row][col];
          if (piece != null && piece.color == _chessGame.currentTurn) {
              setState(() { _selectedSquare = algebraic; });
              _speak("Selected $algebraic");
          }
      } else {
          String move = "$_selectedSquare$algebraic";
          _processMove(move);
          setState(() { _selectedSquare = null; });
      }
  }
  
  void _handleTextInput(String input) {
    _moveController.clear();
    _processMove(input);
  }

  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) => developer.log('onStatus: $val'),
        onError: (val) => developer.log('onError: $val'),
      );
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) {
            if (val.hasConfidenceRating && val.confidence > 0) {
              _handleSpokenText(val.recognizedWords);
            }
          },
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  void _handleSpokenText(String spokenText) {
    _speech.stop();
    setState(() => _isListening = false);
    
    String move = _parseSpokenMove(spokenText);
    if(move.isNotEmpty) {
        _processMove(move);
    } else {
        _speak("I did not understand that. Please use algebraic notation, like 'E 2 to E 4'.");
    }
  }
  
  String _parseSpokenMove(String text) {
    text = text.toLowerCase().replaceAll(' to ', ' ').replaceAll('-', '');
    var parts = text.split(' ');

    if (parts.length == 2 && parts[0].length == 2 && parts[1].length == 2) {
        // "e2 e4"
        return parts[0] + parts[1];
    } else if (parts.length == 3 && parts[1] == "to") {
        // "e2 to e4"
        return parts[0] + parts[2];
    } else if (parts.length == 3) {
        // "pawn to e4" -> needs context
        // This is a much more complex parsing problem.
        // For now, we'll stick to simple algebraic notation.
    }
    return "";
  }
  
  void _processMove(String move) {
    final result = _chessGame.makeMove(move);
    setState(() {
      _gameLog.insert(0, result);
    });
    _speak(result);
  }

  Future<void> _speak(String text) async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.speak(text);
  }

  String _getUnicodePiece(ChessPiece piece) {
    switch (piece.type) {
      case PieceType.King: return piece.color == PieceColor.White ? '♔' : '♚';
      case PieceType.Queen: return piece.color == PieceColor.White ? '♕' : '♛';
      case PieceType.Rook: return piece.color == PieceColor.White ? '♖' : '♜';
      case PieceType.Bishop: return piece.color == PieceColor.White ? '♗' : '♝';
      case PieceType.Knight: return piece.color == PieceColor.White ? '♘' : '♞';
      case PieceType.Pawn: return piece.color == PieceColor.White ? '♙' : '♟';
    }
  }
}
