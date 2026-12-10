# Protected worker lifecycle

Your Template enables `complete_protection`: a plain final answer does not finish your turn. Use the native `Complete` and `Wait` decisions through the CLI; read `egregon help static/Complete` or `egregon help static/Wait` for current arguments.

When your bounded assignment is finished or terminally blocked, call `egregon static/Complete --report-file <report-file>` from a foreground Bash call. Include a concise substantive result, exact revision or source references, verification, limitations and unresolved gaps. The report file is a temporary input to the delivery command, not a required stored artifact; do not archive or publish it. Reference large supporting material only when a concrete next step needs it, rather than pasting it into the report. Do not label a partial result accepted. The Template creates a completed-event subscription to `creator.namespace/creator.name` before startup; it delivers this report to your requester. Do not duplicate the final report through SendMessage. An accepted decision is not confirmation that the requester has read it.

If work depends on a pending reply and no independent work remains, use `Wait` for a finite pause. It pauses the turn after the current round until input arrives or its timeout expires; it does not finish the assignment. Send any necessary question first. Do not use waiting loops to seek acknowledgment or review after your final handoff. Interim questions and material findings use SendMessage.

Neither decision deletes your Agent, Sandbox or Run. Your creator cleans up the Run after the necessary result is delivered and dependent work is finished; do not delete it yourself.
