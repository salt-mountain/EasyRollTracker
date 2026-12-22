# Decisions

Newest first. Each entry: what we decided, what else we considered, and why.

## 2026-12-22: Target client and libraries
- **Decision:** WoW: Forever is the primary target, and the CurseForge listing will be for Forever. Replace ChatThrottleLib, LibDBIcon and CallbackHandler with current versions. Keep LibStub, LibDataBroker and LibWindow.
- **Considered:** updating every library, or only ChatThrottleLib, the one known to be broken.
- **Why:** the three have newer releases or packages that list Forever. LibDataBroker is already current, no need was found to change LibStub, and LibWindow's Forever release is still an alpha.
- **Open:** LibDataBroker is marked "All Rights Reserved" on CurseForge. Clarify its license or remove it before publishing.

## 2026-12-22: Repository history
- **Decision:** start with a single import commit of v2.3.1, in a standalone repository.
- **Considered:** a GitHub fork, or keeping all 221 original commits.
- **Why:** the user preferred a fresh start. The original history is in the ErythroGuild repository.
