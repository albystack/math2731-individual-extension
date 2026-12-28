# Section 1 — Opening puzzle

| Film time | Voiceover |
| --- | --- |
| 0:00–0:05 | Twenty dots. There are twenty factorial ways to put them in order. |
| 0:05–0:11 | One window shows the original tap order. In the other, I shuffled it. |
| 0:11–0:16 | Which path did they tap? A or B? |
| 0:16–0:19 | Keep your answer in mind. |
| 0:19–0:25 | When we try to be random, can the way we move give us away? |

# Section 2 — The experiment

| Film time | Voiceover |
| --- | --- |
| 0:25–0:33 | I built a website called Scatter. The task was to tap where you imagined raindrops landing at random. |
| 0:33–0:41 | Here are two rounds from the same session. On the left, earlier dots stay visible. On the right, they’re hidden. |
| 0:41–0:44 | Scatter still recorded all twenty taps. |
| 0:44–0:49 | Each session had four rounds of each kind, in a random order. |
| 0:49–0:55 | That gave me 12,480 taps in total. Did seeing earlier dots change their spacing? |

# Section 3 — Dot spacing

| Film time | Voiceover |
| --- | --- |
| 0:55–1:00 | Pick one dot. Grow a circle around it until it touches its nearest neighbour. |
| 1:00–1:05 | Do that for every dot. The average of those twenty distances gives us the spacing. |
| 1:05–1:10 | Each point compares one session’s four hidden rounds with its four visible rounds. |
| 1:10–1:16 | In 71 of 78 sessions, the dots were further apart when people could see them. |
| 1:16–1:21 | Now take those same twenty dots and shuffle the order of the taps. |
| 1:21–1:25 | The spacing stays the same. The average step changes. |

# Section 4 — The expected step

| Film time | Voiceover |
| --- | --- |
| 1:25–1:31 | What if we averaged the mean step over all twenty factorial orders? |
| 1:31–1:38 | Twenty taps give us nineteen steps. I’ll call the mean length of those steps T. |
| 1:38–1:45 | Pick any two taps, A and B. Their distance only counts if they’re consecutive. |
| 1:45–1:50 | Treat them as one block. That leaves nineteen objects to arrange. |
| 1:50–1:53 | And the block can face either way. |
| 1:53–2:00 | So, out of twenty factorial orders, twice nineteen factorial keep them together. That’s one in ten. |
| 2:00–2:06 | The same argument works for every one of the hundred and ninety possible pairs. |
| 2:06–2:15 | Each distance gets a weight of one nineteenth when it appears. And it appears one tenth of the time. |
| 2:15–2:20 | So the exact answer is the average of all 190 distances. |
| 2:20–2:25 | The recorded steps were shorter on average. Could that gap be down to chance? |

# Section 5 — Testing the order

| Film time | Voiceover |
| --- | --- |
| 2:25–2:32 | Across 624 rounds, steps fell short by about nine per cent of the square’s width. |
| 2:32–2:39 | I kept the dots fixed, shuffled their order independently within each round, and averaged the gaps again. |
| 2:39–2:47 | I repeated this 9,999 times. Each simulation gives one mean gap. Look how tightly they cluster around zero. |
| 2:47–2:55 | Let’s zoom out. Here’s our observed mean. No simulation got that far from zero in either direction. |
| 2:55–3:00 | Counting the observed result once gives a p-value of one in ten thousand. |
| 3:00–3:05 | Sixteen sessions showed longer steps. Did these preferences persist across conditions? |

# Section 6 — Predicting movement

| Film time | Voiceover |
| --- | --- |
| 3:05–3:15 | Each dot now gets two scores. I averaged the gaps across four visible rounds and four hidden rounds separately. Here, the sign flips. |
| 3:15–3:22 | In 71 of 78 sessions, the signs agreed. The correlation was about 0.875. |
| 3:22–3:31 | Does it matter which scores belong together? I kept the visible scores fixed and shuffled the hidden scores between sessions. |
| 3:31–3:40 | Across 99,999 shuffles, not one correlation was as far from zero as the one we actually observed. |
| 3:40–3:45 | Could we predict the hidden score? Let’s leave out our example session. |
| 3:45–3:51 | I fitted a line to the other 77 sessions, then plugged in our visible score. |
| 3:51–3:56 | The prediction was negative. The actual score was positive. We got the sign wrong. |
| 3:56–4:05 | I repeated this for every session, refitting the line each time. I squared the errors, averaged them, then took the square root. |
| 4:05–4:10 | How does that compare with predicting the mean hidden score of the other sessions? |
| 4:10–4:15 | Using the visible score roughly halved the error. It was closer in 60 sessions. |

# Section 7 — The reveal

| Film time | Voiceover |
| --- | --- |
| 4:15–4:21 | Back to those twenty dots. Take one last look. Which path did you choose? |
| 4:21–4:25 | It was B. A was the shuffle. |
| 4:25–4:33 | B’s steps were shorter on average. Even the shuffle fell below the random-order mean. That clue alone can mislead. |
| 4:33–4:38 | We compared visible and hidden rounds within the same session. |
| 4:38–4:45 | If you tried this again a week later, would you tap the same way? |
