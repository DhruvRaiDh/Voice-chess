# Voice Chess Navigator Blueprint

## Overview

This document outlines the plan for creating a single-file, voice-controlled, two-player chess application in Flutter. The application will feature a complete chess game with move validation, voice commands for piece movement, text-to-speech feedback, and a visual log of the game's progress.

## Core Features

- **Single-File Architecture:** The entire application (UI, logic, state) will be contained within a single `voice_chess_navigator.dart` file.
- **Two-Player Gameplay:** The game will support turn-based play between two human players (White and Black).
- **Standard Chess Rules:** A self-contained chess engine will validate moves based on FIDE rules for piece movement and captures.
- **Voice Control (STT):** Players can speak their moves using natural language (e.g., "Move pawn to E4").
- **Text-to-Speech (TTS) Feedback:** The app will announce executed moves, invalid attempts, and game status updates.
- **Manual Input:** A text field will allow players to enter moves in algebraic notation (e.g., "e2e4").
- **Visual Interface:**
    - A classic 8x8 chessboard with coordinate labels.
    - Unicode characters for chess pieces.
    - A dark theme for comfortable viewing.
    - A scrolling log to display the history of moves.
- **State Management:** Internal state management using `StatefulWidget` and `ChangeNotifier`.

## Implementation Plan

1.  **Dependencies:** Add `speech_to_text`, `flutter_tts`, and `provider` to `pubspec.yaml`.
2.  **File Structure:**
    - Create `lib/voice_chess_navigator.dart` as the main application file.
    - Update `lib/main.dart` to run the `VoiceChessNavigator` app.
3.  **Application Entry Point:**
    - Create the `main()` function and a root `MyApp` widget.
    - Implement a dark theme using `ThemeData.dark()`.
4.  **Chess Game Logic (`ChessGame` class):**
    - Implement a data structure for the 8x8 board.
    - Define piece types and their movement rules (Pawn, Rook, Knight, Bishop, Queen, King).
    - Create a method to initialize the board to the standard starting position.
    - Develop a move validation function to check for legal moves.
    - Implement a function to apply a move and update the board state.
5.  **UI Development (`ChessScreen` Widget):**
    - Build the main layout using `Scaffold` and `Column`.
    - Create the game log display at the top.
    - Construct the 8x8 chessboard grid.
    - Design the control panel with a `TextField` and a voice input `FloatingActionButton`.
6.  **State and UI-Logic (`ChessScreenState`):**
    - Manage the game state, including the current turn, move history, and board representation.
    - Handle user input from the `TextField`.
    - Implement tap-to-move functionality on the board squares.
7.  **Voice Integration:**
    - **STT:** Initialize the `speech_to_text` package. Create a listener that captures voice input and parses it into algebraic notation.
    - **TTS:** Initialize the `flutter_tts` package. Create a helper function to speak messages for move confirmations and errors.
8.  **Final Assembly:**
    - Connect the UI controls to the state management logic.
    - Ensure the central move handling function processes input from all sources (voice, text, tap).
    - Test the complete gameplay loop.
