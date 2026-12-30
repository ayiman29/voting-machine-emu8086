# voting-machine

An 8086 assembly-language voting system that runs in DOS-compatible environments such as EMU8086. The program provides voter registration and login, administrator approval and candidate management, constituency-based voting, live result viewing, election closure, and tied-constituency re-election.

## Features

- User menu for login and registration
- Administrator menu protected by a numeric password
- Voter records with ID, name, 4-digit PIN, and constituency
- One vote per voter
- Constituency-based candidate lists
- Maximum of 100 voters
- Maximum of 9 candidates
- Maximum of 3 candidates per constituency
- Election results showing votes, percentages, totals, winners, and ties
- Re-election support for tied constituencies after the election closes
- Exit option to close the program and return to DOS

## Screenshots

<img width="643" height="363" alt="image" src="https://github.com/user-attachments/assets/ab085415-e611-4a51-b192-a615e6886125" />

## Requirements

- EMU8086 or another 8086/DOS emulator
- DOS interrupt support (`INT 10h`, `INT 21h`)
- A 16-bit x86 environment

## Project Structure

```text
voting-machine/
|-- README.md
`-- codes/
    `-- main.asm
```

## Getting Started

1. Open EMU8086.
2. Open `codes/main.asm`.
3. Assemble and run the program.
4. Use the numeric menu options shown on screen.

All data is held in memory while the program is running. Data is cleared when the program exits or restarts.

## Application Workflow

```text
Main Menu
|
|-- 1 Login
|   |-- Enter voter ID
|   |-- Enter 4-digit PIN
|   |-- Check registration approval
|   `-- Open constituency candidate list
|       |-- Select candidate
|       `-- Confirm and cast one vote
|
|-- 2 Registration
|   |-- Enter voter ID
|   |-- Enter name
|   |-- Enter 4-digit PIN
|   |-- Select constituency
|   `-- Wait for administrator approval
|
|-- 3 Admin
|   |-- Enter password
|   `-- Manage candidates and voters
|
|-- 4 Results
|   `-- View constituency counts and winners
|
`-- 5 Exit
    `-- Close the program and return to DOS
```

## User Guide

### Main Menu

Select `5 - Exit` from the main menu to close the program and return to DOS/EMU8086. Exiting discards all in-memory voter, candidate, and election data.

### Registration

Select `2 - Registration` from the main menu.

1. Enter a voter ID from `1` to `65535`.
2. Enter a name of up to 19 characters.
3. Enter a 4-digit PIN containing only digits.
4. Select constituency `1`, `2`, or `3`.

Voter IDs must be unique. Newly registered voters remain pending until an administrator approves them.

### Login and Voting

Select `1 - Login` from the main menu.

1. Enter the registered voter ID.
2. Enter the 4-digit PIN.
3. If approved, view the candidates in the voter's constituency.
4. Choose a candidate and confirm with `y`.

Each approved voter can vote once. The three PIN-entry attempts are reset for each login.

### Administrator

Select `3 - Admin` from the main menu.

**Default administrator password:** `1234`

The administrator menu supports:

| Option | Action |
| --- | --- |
| `1` | Add a candidate to constituency 1, 2, or 3 |
| `2` | Review and approve pending voters |
| `3` | Close the election |
| `4` | Start re-election for tied constituencies |
| `5` | Return to the main menu |

Candidate names can contain up to 19 characters. Names must be unique, and a constituency cannot contain more than three candidates.

When approving voters, enter `y` or `Y` to approve a displayed voter. Enter any other character to leave that voter pending.

## Election Results

Select `4 - Results` from the main menu. Results are displayed for constituencies `1`, `2`, and `3`.

The display includes:

- Candidate names
- Vote counts
- Percentage of constituency votes
- Total votes
- Winner
- Tie status
- No-vote status

Results can be viewed while the election is open. A closed election is labeled as over, and constituency winners are finalized for reporting.

## Closing an Election and Re-election

1. The administrator enters option `3 - Close Election`.
2. The election state becomes closed.
3. The administrator enters option `4 - Re-election`.
4. The program checks each constituency:
   - Constituencies with no tied candidates are locked.
   - Constituencies with a tie are reset.
   - Previous vote counts in tied constituencies are cleared.
   - Voters in tied constituencies may vote again.
   - The election is reopened only if at least one tied constituency requires re-election.

If no tied constituency is found, the program reports `No tied constituency` and leaves the election closed.

## Data and Capacity

The program uses fixed-size data structures:

| Data | Capacity |
| --- | --- |
| Voters | 100 |
| Candidates | 9 |
| Candidates per constituency | 3 |
| Constituencies | 3 |
| Voter name length | 19 characters plus terminator |
| Candidate name length | 19 characters plus terminator |
| PIN length | 4 digits |

## Notes

- The PIN is stored and verified as digits.
- Candidate vote counts are stored as byte values.
- No persistent database or file storage is used.
- The name and PIN entry routines rely on DOS keyboard input.
- The administrator password is set directly in `main.asm` as `admin_pass dw 1234`.
