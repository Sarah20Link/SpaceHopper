# MOBILE_GAME_DEVELOPMENT_LESSONS.md

Supplementary development guidance for building a small, polished, free-to-play mobile game with AI coding agents.

This document provides practical lessons and working principles. It supplements `GAME_KICKOFF_PROMPT.md` and does not override its game design, scope, monetisation rules, or approval requirements.

---

## 1. Build a game, not a technology demo

The objective is a fun, complete gameplay loop — not an impressive architecture or a large collection of unfinished features.

- Prioritise playable experiences over infrastructure.
- Build one complete feature before starting another.
- Avoid implementing systems that have no immediate gameplay purpose.
- Do not confuse code volume with progress.
- Prefer simple solutions that can be tested and improved.

Always ask: **Does this make the game more enjoyable, understandable, or reliable?**

If not, it probably does not belong in the current milestone.

## 2. Keep the scope under control

Small projects can become unmanageable surprisingly quickly.

- Establish a minimum playable version.
- Break milestones into small, demonstrable deliverables.
- Avoid adding new mechanics while existing ones are unfinished.
- Keep a list of future ideas instead of immediately implementing them.
- Make scope changes explicit and obtain approval.

A finished small game is more valuable than a large collection of partially implemented systems.

## 3. Use vertical slices

Do not build every system independently and hope they work together later.

Build complete gameplay slices that connect:

1. Player input.
2. Movement and interaction.
3. Enemies and hazards.
4. Rewards and resources.
5. Progression.
6. Saving and loading.
7. User interface feedback.

A feature should be tested in the context in which players will actually use it.

For example, ship repair is not complete just because the repair calculation works. The player must be able to earn materials, access the repair interface, understand the cost, perform the repair, and see the result persist.

## 4. Design for mobile from the beginning

Mobile is not simply a desktop game with smaller controls.

Consider mobile constraints throughout development:

- Touch input must feel responsive.
- Buttons must be large enough to use comfortably.
- Important controls should be reachable with natural hand positions.
- UI must adapt to different aspect ratios.
- Respect device safe areas and screen cut-outs.
- Text must remain readable on smaller displays.
- Avoid excessive visual effects and unnecessary processing.
- Handle interruptions, application suspension, and resume correctly.

Test on actual hardware early. Editor testing alone is insufficient.

## 5. Prioritise controls and game feel

Players will notice poor controls before they notice sophisticated architecture.

Pay particular attention to:

- Movement responsiveness.
- Acceleration and deceleration.
- Shooting feedback.
- Collision feedback.
- Hit reactions.
- Camera movement.
- Sound effects.
- Visual feedback for damage and rewards.

Make one change at a time and compare the result.

Do not add screen shake, particles, flashes, or other effects simply because they are available. Every effect should improve feedback without making gameplay harder to read.

## 6. Maintain a consistent art pipeline

Visual consistency matters more than the quantity of artwork.

- Establish the art direction before generating large asset collections.
- Use consistent palettes, proportions, line weights, and silhouettes.
- Define reusable asset specifications.
- Keep animation frame dimensions consistent.
- Use explicit pivots and anchors.
- Separate collision geometry from artwork.
- Maintain an asset manifest.
- Keep generated assets reproducible where possible.

Never overwrite manually created or approved assets.

When using AI-generated artwork, inspect it for inconsistencies, malformed details, readability, and compatibility with the game's established style.

Do not use AI generation as a substitute for art direction.

## 7. Make AI coding agents predictable

AI agents are useful when tasks are specific and their output can be verified.

Give each task:

- A clear objective.
- The files or systems it may modify.
- Relevant architectural constraints.
- Expected behaviour.
- Acceptance criteria.
- Required tests.

Avoid vague instructions such as "improve the game" or "make the combat better."

Prefer:

"Implement shield damage persistence between flight levels. Hull health should restore after successful arrival. Add tests for both behaviours. Do not modify the repair UI."

### Agent coordination

- Give each agent a distinct responsibility.
- Avoid simultaneous edits to shared files.
- Keep tasks small enough to review.
- Require short completion reports.
- Review generated code before accepting it.
- Do not assume an agent's claims mean its implementation works.

Use specialised agents only when they provide a clear benefit. More agents do not automatically mean faster development.

## 8. Review code before integrating it

AI-generated code can look correct while containing hidden problems.

Check for:

- Incorrect signal connections.
- Invalid node paths.
- Unhandled null references.
- Incorrect scene ownership.
- Unnecessary duplicated logic.
- Memory and lifecycle issues.
- Hardcoded values that should be configurable.
- Broken save/load behaviour.
- Features that work only in the editor.

Keep systems understandable. Avoid unnecessary abstractions, excessive inheritance, and overly generic frameworks.

When a task fails twice, stop and reconsider the implementation rather than repeatedly applying similar fixes.

## 9. Test continuously

Testing should be part of every milestone.

A practical testing routine:

1. Run the project.
2. Test the changed feature manually.
3. Test relevant edge cases.
4. Run automated tests.
5. Check for errors and warnings.
6. Test interactions with existing systems.
7. Confirm saving and loading where relevant.
8. Test on a real device when the change affects mobile behaviour.

Maintain a small regression checklist for important gameplay systems.

Never mark a feature complete merely because the project launches.

## 10. Keep progression and economy understandable

Players should understand why they are earning resources and what those resources allow them to do.

- Give rewards clear purposes.
- Make upgrade costs understandable.
- Avoid unnecessary currencies.
- Ensure early progression feels rewarding.
- Make equipment choices meaningful.
- Avoid upgrades that are strictly better in every situation.
- Keep resource requirements consistent.
- Test progression without advertisements or purchases.

Optional monetisation must never be required to make the core economy function.

Balance the game as though the player will never spend money or watch an advertisement.

## 11. Treat monetisation as a separate layer

Do not let monetisation dictate core gameplay design.

Build the game first and introduce monetisation only after the core experience works.

Keep advertising and purchase functionality behind clear interfaces so the game can operate without external SDKs.

Before integration:

- Confirm that the core game is completable without purchases.
- Confirm that advertisements are optional.
- Ensure unavailable advertisements do not break progression.
- Test reward limits and edge cases.
- Review platform policies and privacy requirements.
- Obtain explicit approval before adding real SDKs or tracking.

Never introduce artificial frustration to increase conversion.

## 12. Save systems and persistence

Saving is a gameplay feature, not an afterthought.

Decide early which information must persist:

- Player progression.
- Unlocked planets and areas.
- Research points and materials.
- Ship configuration.
- Equipment ownership.
- Shield state.
- Settings.

Use a versioned save structure so future updates can modify the format safely.

Test:
- Fresh installations.
- Normal save/load cycles.
- Interrupted application sessions.
- Missing or invalid save data.
- Changes between save versions.

Do not assume that a successful save operation guarantees that the data can be loaded correctly.

## 13. Performance and technical discipline

Optimise based on actual problems rather than speculation.

Pay attention to:

- Texture sizes and memory usage.
- Number of active objects.
- Physics processing.
- Particle counts.
- Animation overhead.
- Scene loading.
- Unnecessary per-frame calculations.

Use profiling tools when performance problems appear.

Avoid premature optimisation, but do not ignore mobile constraints until the end.

Keep project dependencies limited and document why each dependency exists.

## 14. Git and change management

Use version control as a safety mechanism.

- Check repository status before making changes.
- Commit after meaningful milestones.
- Use descriptive commit messages.
- Keep unrelated changes separate.
- Review diffs before committing.
- Never overwrite existing user work.
- Avoid large, unexplained refactors.

A useful commit should represent a coherent change that can be understood and, if necessary, reverted.

## 15. Documentation should stay useful

Documentation should help the next development session, not become a second project.

Maintain:

- `CLAUDE.md` for concise agent instructions.
- `docs/design.md` for agreed game mechanics.
- `docs/status.md` for current progress and next actions.
- `docs/decisions.md` for important technical and design decisions.
- This document for reusable development lessons.

Update documentation when decisions change or milestones are completed.

Do not duplicate the entire game specification across multiple documents.

## 16. Playtesting before expansion

Developer assumptions are not a substitute for player feedback.

Once the first vertical slice is complete, let approximately 10–15 people play it.

Observe:

- Whether players understand the controls.
- Whether they understand the objective.
- Whether combat feels satisfying.
- Whether exploration is interesting.
- Whether rewards and progression make sense.
- Where players become confused or frustrated.
- Whether they want to continue playing.

Do not immediately explain how everything works. Observe what players discover naturally.

Prioritise repeated problems over individual preferences.

Use the results to decide what to improve before expanding the game.

## 17. A practical decision hierarchy

When deciding what to work on next, use this order:

1. Does the game currently work?
2. Is the core gameplay enjoyable?
3. Are controls and feedback satisfying?
4. Is progression understandable and fair?
5. Does the game perform reliably on mobile?
6. Is the visual identity consistent?
7. Are there enough reasons to keep playing?
8. Are optional monetisation systems appropriate?

Do not prioritise monetisation, additional content, or technical sophistication while fundamental gameplay problems remain.

---

## Final principle

**Build small, test often, preserve what works, and expand only when the existing experience deserves to grow.**

The goal is not to build the biggest game possible. It is to build a polished, enjoyable game that players genuinely want to return to.
