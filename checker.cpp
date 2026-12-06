#include <iostream>
#include <fstream>
#include <stdlib.h>
#include <sstream>
#include <string>
#include <map>
#include <cerrno>
#include <climits>
#include <limits>

using namespace std;

void cls() {
#ifdef _WIN32
    system("cls");
#else
    cout << "\033[2J\033[H";
#endif
}

// Reads one whitespace-separated token and accepts it only if the WHOLE token is an int,
// so "21.5", "1e3", "0x15" or "21abc" are rejected instead of being read as 21/1/0/21.
// On a bad token it sets failbit, just like `cin >> v`, so callers handle both the same way.
static bool readStrict(int& v) {
    string tok;
    if (!(cin >> tok)) return false;   // end of input
    const char* s = tok.c_str();
    char* end;
    errno = 0;
    long long n = strtoll(s, &end, 10);
    if (end == s || end != s + tok.size() || errno == ERANGE || n < INT_MIN || n > INT_MAX) {
        cin.setstate(ios::failbit);
        return false;
    }
    v = (int)n;
    return true;
}

class Checkers {
    char board[32];
    bool blackTurn = true;
    bool forcedChain;
    bool manualInput;
    bool forcedCapture;
    bool rotateBoard = true; // true: rotate the view on Red's turn
    int lastSquare = -1;
    bool drawAgreed = false;
    int quietPlies = 0;   // plies since the last capture or man move (50-move rule)
    string history;       // one move per line, 1-32 numbering from Black's side, e.g. "6-2", "16x25 25x32"

    static int rowOf(int i) { return i / 4; }
    static int colOf(int i) { return 2 * (i % 4) + (i / 4 % 2 == 0 ? 1 : 0); }
    static int midOf(int x0, int x) {
        return toCell(rowOf(x0) + (rowOf(x) - rowOf(x0)) / 2,
                      colOf(x0) + (colOf(x) - colOf(x0)) / 2);
    }
    static char toKing(char piece) {
        if (piece == 'b') return 'B';
        else if (piece == 'r') return 'R';
        return piece;
    }
    static int toCell(int r, int c) { return r * 4 + c / 2; }
    // Flips between the internal square number and the one the current player sees/types.
    // Out-of-range input maps to -1 (avoids overflow in 31 - x for huge/negative numbers).
    int c(int x) const {
        if (x < 0 || x > 31) return -1;
        return (!rotateBoard || blackTurn) ? x : 31 - x;
    }
    // Players type and see squares as 1-32; internally they are 0-31.
    int fromUser(int t) const { return (t < 1 || t > 32) ? -1 : c(t - 1); }
    int toUser(int x) const { return c(x) + 1; }

    const char* badSquareMsg(int sq, bool inRange) const {
        if (!inRange) return "Must be from 1 to 32!";
        return board[sq] == '0' ? "That square is empty!" : "Wrong color!";
    }

    int squareInput(const string& askString) {
        cout << askString;
        int tmp;
        bool color;
        for (;;) {
            while (!readStrict(tmp)) {
                if (cin.eof()) return -1;
                cout << "Not a valid input! Try again: ";
                cin.clear();
                cin.ignore(numeric_limits<streamsize>::max(), '\n');
            }
            int sq = fromUser(tmp);
            if (cellCheck(sq, color)) return sq;
            cout << badSquareMsg(sq, color) << " Try again: ";
        }
    }

    int squareInput(const string& askString, int moveAvail[8]) {
        cout << askString;
        int tmp;
        bool color;
        for (;;) {
            while (!readStrict(tmp)) {
                if (cin.eof()) return -1;
                cout << "Not a valid input! Try again: ";
                cin.clear();
                cin.ignore(numeric_limits<streamsize>::max(), '\n');
            }
            if (tmp == -1) return -2;   // draw offer
            int sq = fromUser(tmp);
            if (cellCheck(sq, color, moveAvail)) return sq;
            cout << badSquareMsg(sq, color) << " Try again: ";
        }
    }

    static bool readInt(int& v) { 
        while (!readStrict(v)) {
            if (cin.eof()) return false;
            cout << "Not a valid input! Try again: ";
            cin.clear();
            cin.ignore(numeric_limits<streamsize>::max(), '\n');
        }
        return true;
    }

    // Returns -1 for an illegal destination, -2 if input ran out.
    int landingInput(const int list[], int size) {
        int n = 0;
        while (n < size && list[n] != -1) ++n;
        int tmp;

        if (manualInput) {
            cout << "Enter landing square: ";
            if (!readInt(tmp)) return -2;
            for (int i = 0; i < n; ++i)
                if (list[i] == fromUser(tmp)) return list[i];
            cout << "Illegal move! Try again.\n";
            return -1;
        }

        for (int i = 0; i < n; ++i) cout << "[" << i + 1 << "]. " << toUser(list[i]) << '\n';
        cout << "Choose move: ";
        if (!readInt(tmp)) return -2;
        if (tmp >= 1 && tmp <= n) return list[tmp - 1];
        cout << "Not in the list! Try again.\n";
        return -1;
    }

public:
    Checkers() {
        normalMode();
        forcedChain = false;
        manualInput = true;
        forcedCapture = true;
    }

    Checkers(int mode, bool forcedChain, bool manualInput, bool forcedCapture,
             bool rotateBoard = true) {
        if (mode == 0) normalMode();
        else if (mode == 1) insaneMode();
        this->forcedChain = forcedChain;
        this->manualInput = manualInput;
        this->forcedCapture = forcedCapture;
        this->rotateBoard = rotateBoard;
    }

    void normalMode() {
        for (int i = 0; i < 32; ++i)
            board[i] = i < 12 ? 'r' : i < 20 ? '0' : 'b';
    }

    void insaneMode() {
        for (int i = 0; i < 32; ++i)
            board[i] = i < 12 ? 'R' : i < 20 ? '0' : 'B';
    }

    void printBoard() const {
        cout << "$==================$\n";
        for (int k = 0; k < 32; ++k) {
            int idx = c(k); // display and input use the same orientation
            int row = k / 4;
            if (k % 4 == 0) cout << "[ ";
            if (row % 2 == 0) cout << "_ " << board[idx] << " ";
            else              cout << board[idx] << " _ ";
            if (k % 4 == 3) cout << "]\n";
        }
        cout << "$==================$\n";
    }

    bool cellCheck(int x0) const {
        if (x0 < 0 || x0 > 31) return false;
        if (blackTurn) {
            if (board[x0] != 'b' && board[x0] != 'B') return false;
        }
        else {
            if (board[x0] != 'r' && board[x0] != 'R') return false;
        }
        return true;
    }

    bool cellCheck(int x0, bool& color) const {
        color = false; 
        if (x0 < 0 || x0 > 31) return false;
        color = true;
        if (blackTurn) {
            if (board[x0] != 'b' && board[x0] != 'B') return false;
        }
        else {
            if (board[x0] != 'r' && board[x0] != 'R') return false;
        }
        return true;
    }
    // asume moveAvail filled with -1
    bool cellCheck(int x0, int moveAvail[8]) const {
        for (int i = 0; i < 8; ++i) moveAvail[i] = -1;
        if (!cellCheck(x0)) return false;

        int n = 0;
        for (int d = 1; d <= 2; ++d)
            for (int dr = -d; dr <= d; dr += 2 * d)
                for (int dc = -d; dc <= d; dc += 2 * d) {
                    int r = rowOf(x0) + dr, c = colOf(x0) + dc;
                    if (r >= 0 && r < 8 && c >= 0 && c < 8 && moveCheck(x0, toCell(r, c)))
                        moveAvail[n++] = toCell(r, c);
                }
        return true;
    }

    bool cellCheck(int x0, bool& color, int moveAvail[8]) const {
        for (int i = 0; i < 8; ++i) moveAvail[i] = -1;
        if (!cellCheck(x0, color)) return false;

        int n = 0;
        for (int d = 1; d <= 2; ++d)
            for (int dr = -d; dr <= d; dr += 2 * d)
                for (int dc = -d; dc <= d; dc += 2 * d) {
                    int r = rowOf(x0) + dr, c = colOf(x0) + dc;
                    if (r >= 0 && r < 8 && c >= 0 && c < 8 && moveCheck(x0, toCell(r, c)))
                        moveAvail[n++] = toCell(r, c);
                }
        return true;
    }

    bool moveCheck(int x0, int x) const {
        if (x < 0 || x > 31 || board[x] != '0') return false;

        int dr = rowOf(x) - rowOf(x0);
        int dc = colOf(x) - colOf(x0);
        if (dr == 0 || abs(dr) > 2 || abs(dc) != abs(dr)) return false;

        bool king = board[x0] == 'B' || board[x0] == 'R';
        if (!king && (blackTurn ? dr > 0 : dr < 0)) return false;

        if (abs(dr) == 2) {
            char m = board[midOf(x0, x)];
            return blackTurn ? (m == 'r' || m == 'R') : (m == 'b' || m == 'B');
        }
        return true;
    }

    bool chainCaptureAvail(int x0, int chain[4]) const {
        int numChain = 0;
        for (int dr = -2; dr <= 2; dr += 4)
            for (int dc = -2; dc <= 2; dc += 4) {
                int r = rowOf(x0) + dr, c = colOf(x0) + dc;
                if (r >= 0 && r < 8 && c >= 0 && c < 8 && moveCheck(x0, toCell(r, c)))
                    chain[numChain++] = toCell(r, c);
            }
        return (numChain > 0);
    }

    // At most 12 enemy pieces can be captured in one turn.
    int resolveChain(int x0, int chain[12]) const {
        Checkers t(*this); // simulate without changing the real board
        int n = 0;
        for (int i = 0; i < 12; ++i) chain[i] = -1;

        while (n < 12) {
            int jumps[4] = {-1, -1, -1, -1};
            if (!t.chainCaptureAvail(x0, jumps) || jumps[1] != -1) break;
            chain[n++] = jumps[0];   // landing square of each forced jump
            t.capture(x0, jumps[0]);
            x0 = jumps[0];
            // capture() promotes immediately; the next jump may go backward.
        }
        return x0;
    }

    bool hasLost() const {
        int moves[8];
        for (int i = 0; i < 32; ++i)
            if (cellCheck(i, moves) && moves[0] != -1) return false;
        return true;
    }

    void moveTo(int x0, int x) {
        swap(board[x0], board[x]);
        // Promote on landing, before checking any continuation.
        if ((board[x] == 'b' && rowOf(x) == 0) ||
            (board[x] == 'r' && rowOf(x) == 7))
            promotion(x);
    }

    void capture(int x0, int x) {
        moveTo(x0, x);
        board[midOf(x0, x)] = '0';
    }

    void promotion(int x) { 
        board[x] = toKing(board[x]); 
    }

    bool mustCapture() const { 
        if (!forcedCapture) return false;
        int jumps[4];
        for (int i = 0; i < 32; ++i)
            if (cellCheck(i) && chainCaptureAvail(i, jumps)) return true;
        return false;
    }

    static void keepJumps(int x0, int moves[8]) {
        int n = 0;
        for (int i = 0; i < 8 && moves[i] != -1; ++i)
            if (abs(rowOf(moves[i]) - rowOf(x0)) == 2) moves[n++] = moves[i];
        for (int i = n; i < 8; ++i) moves[i] = -1;
    }

    // Returns false if input ran out before the move (or draw answer) was complete.
    bool move() {
        cout << (blackTurn ? "Black's turn." : "Red's turn.") << endl;

        bool capOnly = mustCapture();                // a jump exists somewhere, so a jump is mandatory
        if (capOnly) cout << "You must capture.\n";

        int moves[8];
        int x0, x;
        for (;;) {
            x0 = squareInput("Enter starting square (-1 to offer a draw): ", moves);
            if (x0 == -2) {
                cout << (blackTurn ? "Red" : "Black") << ", accept the draw? (1 = yes, 0 = no): ";
                int ans;
                if (!readInt(ans)) return false;
                if (ans == 1) { drawAgreed = true; return true; }
                cout << "Draw declined.\n";
                continue;
            }
            if (x0 < 0) return false;
            if (capOnly) keepJumps(x0, moves);
            if (moves[0] == -1) {
                cout << (capOnly ? "That piece has no capture.\n" : "That piece has no moves.\n");
                continue;
            }
            x = landingInput(moves, 8);
            if (x == -2) return false;
            if (x == -1) continue; // Choose the starting square again.
            break;
        }

        bool man = board[x0] == 'b' || board[x0] == 'r';
        // Keep the original piece type for the quiet-move counter.

        string rec;
        for (;;) {
            bool jump = abs(rowOf(x) - rowOf(x0)) == 2;
            if (jump) capture(x0, x); else moveTo(x0, x);
            if (!rec.empty()) rec += ' ';
            rec += to_string(x0 + 1) + (jump ? 'x' : '-') + to_string(x + 1);
            x0 = x;
            if (!jump) break; // promotion does not end a capture chain

            if (forcedChain) {
                int path[12];
                resolveChain(x0, path);
                for (int i = 0; i < 12 && path[i] != -1; ++i) {
                    capture(x0, path[i]);
                    rec += ' ' + to_string(x0 + 1) + 'x' + to_string(path[i] + 1);
                    x0 = path[i];
                }
            }

            int chainMoves[4] = {-1, -1, -1, -1};
            if (!chainCaptureAvail(x0, chainMoves)) break;

            cls();
            printBoard();
            cout << "Chain! Keep jumping with the same piece.\n";
            // During a capture chain, only the destination may be chosen again.
            do {
                x = landingInput(chainMoves, 4);
                if (x == -2) return false;
            } while (x == -1);
        }

        history += rec + '\n';
        quietPlies = (man || rec.find('x') != string::npos) ? 0 : quietPlies + 1;
        blackTurn = !blackTurn;
        return true;
    }

    // Load a custom position in fixed Black-side numbering (1-32).
    // A position is not a saved match: history and draw counters start anew.
    bool loadPosition(const string& filename) {
        ifstream in(filename, ios::binary);
        if (!in) return false;
        string data;
        char ch;
        int bytes = 0;
        while (in.get(ch)) {
            if (++bytes > 1024) return false;
            if (ch == ' ' || ch == '\t' || ch == '\r' || ch == '\n') continue;
            if (data.size() == 33) return false;
            data += ch;
        }
        if (!in.eof() || data.size() != 33 ||
            (data[0] != 'b' && data[0] != 'r')) return false;
        int red = 0, black = 0;
        for (int i = 0; i < 32; ++i) {
            char c = data[i + 1];
            if (c == 'r' || c == 'R') ++red;
            else if (c == 'b' || c == 'B') ++black;
            else if (c != '0') return false;
            if ((c == 'b' && i < 4) || (c == 'r' && i >= 28)) return false;
        }
        if (red > 12 || black > 12 || red + black == 0) return false;
        // Commit only after the entire file has passed validation.
        for (int i = 0; i < 32; ++i) board[i] = data[i + 1];
        blackTurn = data[0] == 'b';
        drawAgreed = false;
        quietPlies = 0;
        lastSquare = -1;
        history.clear();
        return true;
    }

    friend int main();
};
// Reads an int in [lo, hi]; returns false on EOF.
static bool readChoice(const string& prompt, int lo, int hi, int& out) {
    cout << prompt;
    for (;;) {
        if (!readStrict(out)) {
            if (cin.eof()) return false;
            cin.clear();
            cin.ignore(numeric_limits<streamsize>::max(), '\n');
        }
        else if (out >= lo && out <= hi) return true;
        cout << "Enter a number from " << lo << " to " << hi << ": ";
    }
}

int main() {
    for (;;) {   // one iteration per game
        cls();
        cout << "========= CHECKERS =========\n";

        int mode = 0, chain, manual, capture, rotate, load;
        if (!readChoice("Start (0 = new game, 1 = load position): ", 0, 1, load)) return 0;
        if (!load && !readChoice("Mode (0 = normal, 1 = insane/all kings): ", 0, 1, mode)) return 0;
        if (!readChoice("Auto-resolve single-path chains? (0 = no, 1 = yes): ", 0, 1, chain) ||
            !readChoice("Landing input (0 = pick from list, 1 = type square): ", 0, 1, manual) ||
            !readChoice("Forced capture? (0 = no, 1 = yes): ", 0, 1, capture) ||
            !readChoice("Rotate board each turn? (0 = fixed, 1 = rotate): ", 0, 1, rotate))
            return 0;

        Checkers game(mode, chain, manual, capture, rotate);
        if (load) {
            cout << "Enter position file path: ";
            cin.ignore(numeric_limits<streamsize>::max(), '\n');
            string filename;
            if (!getline(cin, filename)) return 0;
            if (!filename.empty() && filename.back() == '\r') filename.pop_back();
            if (!game.loadPosition(filename)) {
                cout << "Invalid or unreadable position file. Returning to setup.\n";
                // Do not clear the error immediately on returning to setup.
                int retry;
                if (!readChoice("Return to setup? (0 = exit, 1 = yes): ", 0, 1, retry) || !retry) return 0;
                continue;
            }
            cout << "Position loaded.\n";
        }
        map<string, int> seen;   // position (board + side to move) -> times reached
        string result;

        for (;;) {
            cls();
            game.printBoard();

            if (game.drawAgreed) { result = "Draw by agreement."; break; }
            if (game.hasLost()) {   // current player has no legal move (or no pieces)
                result = game.blackTurn ? "Red wins!" : "Black wins!";
                break;
            }
            if (++seen[string(game.board, 32) + (game.blackTurn ? 'b' : 'r')] == 3) {
                result = "Draw by threefold repetition.";
                break;
            }
            if (game.quietPlies >= 100) {   // 50 moves each with no capture or man move
                result = "Draw by the 50-move rule.";
                break;
            }

            // Check move()'s result, not cin.eof(): a final number with no trailing
            // newline sets eofbit even though the move itself went through.
            if (!game.move()) {
                cout << "\nInput closed. Game aborted.\n";
                return 0;
            }
        }

        cout << result << "\n\nMoves:\n" << game.history;

        int again;
        if (!readChoice("\nPlay again? (0 = no, 1 = yes): ", 0, 1, again) || !again) return 0;
    }
}