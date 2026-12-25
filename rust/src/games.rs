use crate::models::{MemoryBest, MinesBest, State2048, TttStats};
use rand::seq::SliceRandom;
use rand::Rng;
use serde::{Deserialize, Serialize};

// ==================== 2048 ====================

pub fn create_empty_2048_board() -> Vec<Vec<i32>> {
    vec![vec![0; 4]; 4]
}

pub fn add_random_tile_2048(board: &[Vec<i32>]) -> Vec<Vec<i32>> {
    let mut empty = Vec::new();
    for r in 0..4 {
        for c in 0..4 {
            if board[r][c] == 0 {
                empty.push((r, c));
            }
        }
    }
    let mut next = board.to_vec();
    if empty.is_empty() {
        return next;
    }
    let mut rng = rand::thread_rng();
    let &(r, c) = empty.choose(&mut rng).unwrap();
    next[r][c] = if rng.gen::<f64>() < 0.9 { 2 } else { 4 };
    next
}

pub fn new_game_2048() -> State2048 {
    let b1 = add_random_tile_2048(&create_empty_2048_board());
    let b2 = add_random_tile_2048(&b1);
    State2048 {
        board: b2,
        score: 0,
        won: false,
        over: false,
        prev_board: None,
        prev_score: None,
    }
}

fn slide_row_left(row: &[i32]) -> (Vec<i32>, i32, bool) {
    let non_zero: Vec<i32> = row.iter().copied().filter(|&v| v != 0).collect();
    let mut res = Vec::with_capacity(4);
    let mut gained = 0;
    let mut merged = false;
    let mut i = 0;
    while i < non_zero.len() {
        if i + 1 < non_zero.len() && non_zero[i] == non_zero[i + 1] {
            let val = non_zero[i] * 2;
            res.push(val);
            gained += val;
            merged = true;
            i += 2;
        } else {
            res.push(non_zero[i]);
            i += 1;
        }
    }
    while res.len() < 4 {
        res.push(0);
    }
    (res, gained, merged)
}

fn rotate_cw(board: &[Vec<i32>]) -> Vec<Vec<i32>> {
    let mut res = create_empty_2048_board();
    for r in 0..4 {
        for c in 0..4 {
            res[c][3 - r] = board[r][c];
        }
    }
    res
}

pub fn has_moves_2048(board: &[Vec<i32>]) -> bool {
    for r in 0..4 {
        for c in 0..4 {
            if board[r][c] == 0 {
                return true;
            }
            if r + 1 < 4 && board[r][c] == board[r + 1][c] {
                return true;
            }
            if c + 1 < 4 && board[r][c] == board[r][c + 1] {
                return true;
            }
        }
    }
    false
}

pub fn move_2048(state: &State2048, dir: &str) -> (State2048, bool, bool) {
    let rotations = match dir {
        "left" => 0,
        "down" => 1,
        "right" => 2,
        "up" => 3,
        _ => return (state.clone(), false, false),
    };

    let mut rotated = state.board.clone();
    for _ in 0..rotations {
        rotated = rotate_cw(&rotated);
    }

    let mut moved = false;
    let mut gained = 0;
    let mut merged = false;
    let mut slid = Vec::with_capacity(4);
    for row in &rotated {
        let (new_row, g, m) = slide_row_left(row);
        if new_row != *row {
            moved = true;
        }
        gained += g;
        if m {
            merged = true;
        }
        slid.push(new_row);
    }

    if !moved {
        return (state.clone(), false, false);
    }

    let reverse = (4 - rotations) % 4;
    let mut final_board = slid;
    for _ in 0..reverse {
        final_board = rotate_cw(&final_board);
    }
    final_board = add_random_tile_2048(&final_board);

    let has_2048 = final_board.iter().any(|r| r.iter().any(|&v| v >= 2048));
    let over = !has_moves_2048(&final_board);

    let next_state = State2048 {
        board: final_board,
        score: state.score + gained,
        won: state.won || has_2048,
        over,
        prev_board: Some(state.board.clone()),
        prev_score: Some(state.score),
    };
    (next_state, true, merged)
}

pub fn undo_2048(state: &State2048) -> State2048 {
    if let (Some(pb), Some(ps)) = (&state.prev_board, state.prev_score) {
        State2048 {
            board: pb.clone(),
            score: ps,
            won: state.won,
            over: false,
            prev_board: None,
            prev_score: None,
        }
    } else {
        state.clone()
    }
}

// ==================== MINESWEEPER ====================

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct MinesCell {
    pub row: i32,
    pub col: i32,
    pub is_mine: bool,
    pub revealed: bool,
    pub flagged: bool,
    pub adjacent: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct MinesGameState {
    pub difficulty: String, // "easy" | "medium"
    pub size: i32,
    pub mines_count: i32,
    pub initialized: bool,
    pub status: String, // "playing" | "won" | "lost"
    pub grid: Vec<Vec<MinesCell>>,
}

pub fn new_mines_game(difficulty: &str) -> MinesGameState {
    let (diff, size, mines_count) = if difficulty == "medium" {
        ("medium", 10, 18)
    } else {
        ("easy", 8, 10)
    };
    let mut grid = Vec::with_capacity(size as usize);
    for r in 0..size {
        let mut row = Vec::with_capacity(size as usize);
        for c in 0..size {
            row.push(MinesCell {
                row: r,
                col: c,
                is_mine: false,
                revealed: false,
                flagged: false,
                adjacent: 0,
            });
        }
        grid.push(row);
    }
    MinesGameState {
        difficulty: diff.to_string(),
        size,
        mines_count,
        initialized: false,
        status: "playing".to_string(),
        grid,
    }
}

fn populate_mines(state: &mut MinesGameState, safe_r: i32, safe_c: i32) {
    let size = state.size;
    let mut candidates = Vec::new();
    for r in 0..size {
        for c in 0..size {
            if (r - safe_r).abs() <= 1 && (c - safe_c).abs() <= 1 {
                continue;
            }
            candidates.push((r as usize, c as usize));
        }
    }
    let mut rng = rand::thread_rng();
    candidates.shuffle(&mut rng);
    for &(mr, mc) in candidates.iter().take(state.mines_count as usize) {
        state.grid[mr][mc].is_mine = true;
    }

    for r in 0..size as usize {
        for c in 0..size as usize {
            if state.grid[r][c].is_mine {
                continue;
            }
            let mut count = 0;
            for dr in -1..=1 {
                for dc in -1..=1 {
                    let nr = r as i32 + dr;
                    let nc = c as i32 + dc;
                    if nr >= 0
                        && nr < size
                        && nc >= 0
                        && nc < size
                        && state.grid[nr as usize][nc as usize].is_mine
                    {
                        count += 1;
                    }
                }
            }
            state.grid[r][c].adjacent = count;
        }
    }
    state.initialized = true;
}

pub fn reveal_mines_cell(mut state: MinesGameState, row: i32, col: i32) -> MinesGameState {
    if state.status != "playing" || row < 0 || row >= state.size || col < 0 || col >= state.size {
        return state;
    }
    let r = row as usize;
    let c = col as usize;
    if state.grid[r][c].revealed || state.grid[r][c].flagged {
        return state;
    }

    if !state.initialized {
        populate_mines(&mut state, row, col);
    }

    if state.grid[r][c].is_mine {
        for row_cells in &mut state.grid {
            for cell in row_cells {
                if cell.is_mine {
                    cell.revealed = true;
                }
            }
        }
        state.status = "lost".to_string();
        return state;
    }

    let size = state.size;
    let mut queue = vec![(r, c)];
    while let Some((cr, cc)) = queue.pop() {
        if state.grid[cr][cc].revealed || state.grid[cr][cc].flagged {
            continue;
        }
        state.grid[cr][cc].revealed = true;
        if state.grid[cr][cc].adjacent == 0 {
            for dr in -1..=1 {
                for dc in -1..=1 {
                    if dr == 0 && dc == 0 {
                        continue;
                    }
                    let nr = cr as i32 + dr;
                    let nc = cc as i32 + dc;
                    if nr >= 0 && nr < size && nc >= 0 && nc < size {
                        let (nur, nuc) = (nr as usize, nc as usize);
                        if !state.grid[nur][nuc].revealed && !state.grid[nur][nuc].is_mine {
                            queue.push((nur, nuc));
                        }
                    }
                }
            }
        }
    }

    let unrevealed_safe = state
        .grid
        .iter()
        .flatten()
        .filter(|cell| !cell.is_mine && !cell.revealed)
        .count();
    if unrevealed_safe == 0 {
        state.status = "won".to_string();
    }
    state
}

pub fn toggle_mines_flag(mut state: MinesGameState, row: i32, col: i32) -> MinesGameState {
    if state.status != "playing" || row < 0 || row >= state.size || col < 0 || col >= state.size {
        return state;
    }
    let cell = &mut state.grid[row as usize][col as usize];
    if !cell.revealed {
        cell.flagged = !cell.flagged;
    }
    state
}

// ==================== MEMORY ====================

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct MemoryCard {
    pub id: i32,
    pub pair_id: i32,
    pub flipped: bool,
    pub matched: bool,
}

pub fn create_memory_deck(mode: &str) -> Vec<MemoryCard> {
    let pairs = if mode == "hard" { 10 } else { 8 };
    let mut cards = Vec::with_capacity(pairs * 2);
    for p in 0..pairs as i32 {
        cards.push(MemoryCard { id: p * 2, pair_id: p, flipped: false, matched: false });
        cards.push(MemoryCard { id: p * 2 + 1, pair_id: p, flipped: false, matched: false });
    }
    let mut rng = rand::thread_rng();
    cards.shuffle(&mut rng);
    cards
}

// ==================== TIC-TAC-TOE ====================

pub const TTT_WIN_LINES: [[usize; 3]; 8] = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
];

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct TttWinnerResult {
    pub winner: Option<String>, // "X" | "O" | "draw" | None
    pub line: Vec<i32>,
}

pub fn get_ttt_winner(board: &[String]) -> TttWinnerResult {
    for line in TTT_WIN_LINES {
        let (a, b, c) = (line[0], line[1], line[2]);
        if !board[a].is_empty() && board[a] == board[b] && board[a] == board[c] {
            return TttWinnerResult {
                winner: Some(board[a].clone()),
                line: vec![a as i32, b as i32, c as i32],
            };
        }
    }
    if board.iter().all(|c| !c.is_empty()) {
        return TttWinnerResult {
            winner: Some("draw".to_string()),
            line: vec![],
        };
    }
    TttWinnerResult {
        winner: None,
        line: vec![],
    }
}

fn minimax(board: &mut [String; 9], is_max: bool, depth: i32) -> i32 {
    let w = get_ttt_winner(board).winner;
    if w.as_deref() == Some("O") {
        return 10 - depth;
    }
    if w.as_deref() == Some("X") {
        return depth - 10;
    }
    if w.as_deref() == Some("draw") {
        return 0;
    }
    if is_max {
        let mut best = i32::MIN;
        for i in 0..9 {
            if board[i].is_empty() {
                board[i] = "O".to_string();
                best = best.max(minimax(board, false, depth + 1));
                board[i].clear();
            }
        }
        best
    } else {
        let mut best = i32::MAX;
        for i in 0..9 {
            if board[i].is_empty() {
                board[i] = "X".to_string();
                best = best.min(minimax(board, true, depth + 1));
                board[i].clear();
            }
        }
        best
    }
}

pub fn choose_ttt_bot_move(board: &[String], difficulty: &str) -> i32 {
    if board.len() != 9 {
        return -1;
    }
    let empty: Vec<usize> = board
        .iter()
        .enumerate()
        .filter_map(|(i, v)| if v.is_empty() { Some(i) } else { None })
        .collect();
    if empty.is_empty() {
        return -1;
    }
    if difficulty == "easy" && rand::thread_rng().gen::<f64>() < 0.45 {
        return *empty.choose(&mut rand::thread_rng()).unwrap() as i32;
    }

    let mut arr: [String; 9] = std::array::from_fn(|i| board[i].clone());
    let mut best_score = i32::MIN;
    let mut best_move = empty[0];
    for &idx in &empty {
        arr[idx] = "O".to_string();
        let score = minimax(&mut arr, false, 0);
        arr[idx].clear();
        if score > best_score {
            best_score = score;
            best_move = idx;
        }
    }
    best_move as i32
}

// ==================== GAME RECORDS SUMMARY ====================

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Default)]
#[serde(rename_all = "camelCase")]
pub struct GamesRecords {
    pub best_2048: i32,
    pub state_2048: Option<State2048>,
    pub mines_best: MinesBest,
    pub memory_best: MemoryBest,
    pub reaction_best: Option<i64>,
    pub ttt_stats: TttStats,
    pub games_muted: bool,
}

impl Default for MinesBest {
    fn default() -> Self {
        Self { easy: None, medium: None }
    }
}

impl Default for MemoryBest {
    fn default() -> Self {
        Self { easy: None, hard: None }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_2048_slide_and_undo() {
        let mut s = State2048 {
            board: vec![
                vec![2, 2, 4, 0],
                vec![0, 0, 0, 0],
                vec![0, 0, 0, 0],
                vec![0, 0, 0, 0],
            ],
            score: 0,
            won: false,
            over: false,
            prev_board: None,
            prev_score: None,
        };
        let (next, moved, merged) = move_2048(&s, "left");
        assert!(moved && merged);
        assert_eq!(next.score, 4);
        assert_eq!(next.board[0][0], 4);
        assert_eq!(next.board[0][1], 4);
        let undone = undo_2048(&next);
        assert_eq!(undone.score, 0);
        assert_eq!(undone.board[0], vec![2, 2, 4, 0]);
        s.over = !has_moves_2048(&s.board);
        assert!(!s.over);
    }

    #[test]
    fn test_minesweeper_safe_first_click_and_flag() {
        let g = new_mines_game("easy");
        assert_eq!(g.size, 8);
        assert_eq!(g.mines_count, 10);
        let g2 = reveal_mines_cell(g, 3, 3);
        assert!(g2.initialized);
        assert!(!g2.grid[3][3].is_mine);
        assert!(g2.grid[3][3].revealed);
        assert_eq!(g2.status, "playing");

        let g3 = toggle_mines_flag(g2, 0, 0);
        if !g3.grid[0][0].revealed {
            assert!(g3.grid[0][0].flagged);
        }
    }

    #[test]
    fn test_memory_deck_counts() {
        assert_eq!(create_memory_deck("easy").len(), 16);
        assert_eq!(create_memory_deck("hard").len(), 20);
    }

    #[test]
    fn test_ttt_minimax_blocks_win() {
        let board = vec![
            "X".into(), "X".into(), "".into(),
            "".into(), "O".into(), "".into(),
            "".into(), "".into(), "".into(),
        ];
        let mv = choose_ttt_bot_move(&board, "hard");
        assert_eq!(mv, 2);
    }
}
