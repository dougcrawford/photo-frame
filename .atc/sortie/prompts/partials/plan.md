{{ define "plan" -}}
## Mode: plan

Plan the change; do not make it yet. Do not edit any tracked file.

1. Read the issue and the parts of the repository it touches.
2. Write an implementation plan to `.atc/plan.md` in Markdown: the approach, the files
   you expect to change, how you will test it, and any open questions for the project's
   maintainers. Keep it short enough to review in a few minutes.
{{- if or .park .comment_feed.new }}
3. If the comments above are the maintainers' review of a plan you wrote earlier, this is
   a revision: rewrite `.atc/plan.md` so it addresses every comment, and say briefly at
   the top what changed. Do not repeat the earlier plan unchanged.
{{- end }}

When the plan is written, stop and ask for review by running exactly:

    mkdir -p .sortie && printf '%s\n' "blocked" "Plan ready for review in the plan comment." > .sortie/status

atc then posts the plan as a comment on the issue and moves the issue to
"Plan Review". A maintainer approves the plan by moving the issue to
"Approved", or asks for changes by commenting and moving it back to
"Todo".
{{- end }}
