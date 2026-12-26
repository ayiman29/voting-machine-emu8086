# voting-machine — Work Division

This document divides the seven project features among three people and maps each responsibility to the existing code in [`codes/main.asm`](codes/main.asm). Procedure and data line numbers refer to the current version of that file; they may shift if the code changes.

## Team Responsibilities

### Person 1 — Voter Registration and Authentication

**Assigned features**

1. Voter Registration
2. Voter Authentication and Duplicate Voting Prevention — registration and login portion

**Code ownership**

| Code | Lines | Responsibility |
| --- | ---: | --- |
| Voter data declarations | 23–36 | Store voter IDs, PINs, names, constituencies, approval state, vote state, and login-attempt state |
| Main menu dispatch | 190–278 | Route registration and login selections to their procedures |
| `REGISTER` | 282–365 | Collect voter details, reject duplicate IDs, validate constituency, and create a pending voter record |
| `READNUM` | 367–391 | Shared numeric input routine used by registration and login |
| `LOGINPROC` | 397–473 | Find the voter ID, verify the PIN, enforce approval, and pass an approved voter to `VOTE` |
| `APPROVE` | 607–663 | Admin-side review and approval of pending voter records; coordinate with Person 2 because this procedure is called from the admin menu |

**Expected flow**

`Main Menu → Registration → voter record pending → Admin approval → Login → ID/PIN verification → VOTE`

**Boundary with Person 2:** Person 1 owns voter identity, login, and approval state. Person 2 owns the duplicate-vote enforcement point inside `VOTE`: check `voter_status` before showing candidates and set it only after a confirmed vote is recorded.

### Person 2 — Candidates, Voting, and Constituencies

**Assigned features**

2. Voter Authentication and Duplicate Voting Prevention — duplicate-vote enforcement portion  
3. Candidate Registration  
4. Voting Process  
5. Zone/Constituency Wise Voting

**Code ownership**

| Code | Lines | Responsibility |
| --- | ---: | --- |
| Candidate and voting data declarations | 41–52 | Store candidate names, constituencies, vote totals, election state, and displayed candidate indexes |
| `ADMINPROC` | 480–520 | Route administrator actions to candidate registration, voter approval, election closure, and re-election |
| `ADDCAND` | 523–603 | Register candidates, validate constituency, enforce candidate limits, and reject duplicate names |
| `VOTE` | 687–778 | Check election/constituency state and prior voting; list only candidates from the voter's constituency; accept and confirm a choice; record the vote and mark the voter as having voted |

**Expected flow**

`Admin adds candidates by constituency → approved voter logs in → VOTE checks election and voter status → candidates in voter's constituency are listed → voter selects and confirms → candidate vote count increments and voter status is set`

**Integration point:** Keep candidate array indexes consistent across `ADDCAND`, `VOTE`, `TALLY`, and `RESULTPROC`. `VOTE` increments `cand_votes` using the candidate's real index, not the position shown in the voter's short list.

### Person 3 — Results Analytics and Tied Re-election

**Assigned features**

6. Vote Counting and Result Display (Analytics only)
7. Re-election when Results Tied

**Code ownership**

| Code | Lines | Responsibility |
| --- | ---: | --- |
| Results and re-election data declarations | 55–64 | Store the constituency being processed, totals, maximum votes, tie state, winner index, and re-election/lock state; `zone_done` is shared with `VOTE` |
| `PRINTNUM` | 665–682 | Shared integer display routine used by result and re-election output |
| `RESULTPROC` | 783–890 | Display candidate vote counts and percentages by constituency, totals, and applicable result status |
| `TALLY` | 895–924 | Calculate constituency candidate count, total votes, maximum votes, tie state, and winner index |
| `REELECT` | 926–985 | Require a closed election, identify tied constituencies, clear their votes and voter status, unlock them, and reopen voting when a tie needs a re-election |

**Expected flow**

`Results request or admin re-election → TALLY processes a constituency → RESULTPROC displays analytics / REELECT checks ties → tied constituency votes and voter status reset → election reopens for the tied constituency`

**Analytics scope:** This feature displays election data and does not persist or export reports. Coordinate any changes to `TALLY` with Person 2, since the vote totals it reads are updated by `VOTE`.

## End-to-End Program Flow

```text
MAIN initializes DS
  |
  v
Main menu
  |-- 1 Login ----------------> LOGINPROC
  |                              |-- locate voter ID
  |                              |-- validate PIN and approval
  |                              `-- VOTE
  |                                   |-- election open?
  |                                   |-- constituency unlocked?
  |                                   |-- voter has not voted?
  |                                   |-- list candidates in voter constituency
  |                                   `-- confirm choice; update vote and voter status
  |
  |-- 2 Registration ----------> REGISTER
  |                              `-- create pending voter record
  |
  |-- 3 Admin -----------------> ADMINPROC
  |                              |-- ADDCAND
  |                              |-- APPROVE
  |                              |-- close election
  |                              `-- REELECT -> TALLY
  |
  `-- 4 Results ---------------> RESULTPROC -> TALLY
```

## Shared Integration Rules

- **Shared file:** All three people edit `codes/main.asm`. Agree on the shared data layout before changing array sizes or indexes.
- **Voter indexes:** `voter_count` is a record count. Voter arrays are indexed by voter number; `voter_ids` uses word-sized entries, while most other voter arrays use byte-sized entries.
- **Candidate indexes:** Candidate arrays use a zero-based candidate index. Candidate names occupy 20 bytes each; the candidate's constituency and vote count use the same candidate index.
- **Constituencies:** User-facing constituency numbers are `1`–`3`; candidate and voter records store those numbers. `zone_done` is indexed from zero, so code converting a constituency to that array must subtract one.
- **Approval and voting are separate:** A voter must be approved before `LOGINPROC` calls `VOTE`. Approval does not count as a vote.
- **Duplicate-vote invariant:** A voter's `voter_status` must only change to `1` after the selected candidate's `cand_votes` value has been incremented. Re-election resets both for voters and candidates in the tied constituency.
- **Admin menu integration:** Add or change admin actions through `ADMINPROC`; do not create a second menu path that bypasses it.

## Suggested Integration Order

1. Person 1 confirms voter record layout, registration, authentication, and approval behavior.
2. Person 2 uses those voter records and agrees on candidate array indexes before implementing candidate registration and voting.
3. Person 3 consumes the candidate vote totals and constituency values established by Person 2.
4. Integrate the three parts in the shared assembly file and test the complete path: register → approve → add candidates → log in → vote → view results → close election → re-elect a tied constituency.
