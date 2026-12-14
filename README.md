# Valves Security Training

Working through the challenges on [Valves Security's Auditor Training Hub](https://training.valvessecurity.com/), and writing a Foundry test for each one that can be proven with a test.

## Spoilers
The Foundry tests demonstrate the vulnerabilities present in each challenge. If you're using this repository to learn, I recommend attempting each challenge on the Valves Security Auditor Training Hub before looking at the tests.

## Structure
- `src/<Class>/`: vulnerable contracts
- `test/<Class>/`: exploit tests

## Run

```shell
forge test
```