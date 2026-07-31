# Spec delta: golem-proposer

## ADDED Requirements

### Requirement: Creation keeps its fault

`Golem.spawn`'s continuation SHALL answer `Answer` (`ABytes | ANo`) rather than
bare bytes, so a provider fault on a creation reaches the caller as the
`Refusal` it is (`Golem.no`, path `golem/<provider>/<fault>`) instead of
collapsing to the empty string — an empty string reads as a document the shape
gate refuses, which misnames a wire fault as a grammar refusal (the same
wrong-answer-that-looks-correct class Q-golem-3 found and fixed for the sync
driver). `Golem.create` SHALL remain the synchronous byte driver over `spawn`
with its signature unchanged, collapsing `ANo` to the empty string as it does
today. The repair loop's policy, bound, and `Asker` shape SHALL NOT move.

#### Scenario: A creation fault is a refusal, not empty bytes
- **GIVEN** a taped wire answering `WFault(Quota, msg)`
- **WHEN** `spawn` is driven
- **THEN** the continuation receives `ANo` whose refusal path is `golem/cerebras/quota` and whose message is the provider's

#### Scenario: The sync driver's bytes do not move
- **GIVEN** the existing `tests.TestWire` suite adjusted only for the signature
- **WHEN** `kernel/verify_golem.sh` runs
- **THEN** every leg passes, and `create` still returns bytes on a wire that answers inside the call
