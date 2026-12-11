require('./mock_env.js');
const assert = require('assert');
const { Settings } = require('../kernel/settings.js');
const { Simulator } = require('../kernel/providers/simulator/simulator.js');

(async () => {
  assert.strictEqual(Settings.manualControl.teamA, true, 'manual control must be enabled by default');
  assert.strictEqual(Settings.manualControl.teamB, false, 'second human team stays disabled');
  Settings.HEADLESS = true;
  const sim = new Simulator({ seed: 20261211 });
  await sim.start();
  assert.strictEqual(sim.players.length, 22, 'a full 11v11 match must be created');
  assert.strictEqual(sim.teamA.getOutfieldPlayers().length, 10, 'Team A must have 10 outfield players');
  assert.strictEqual(sim.teamB.getOutfieldPlayers().length, 10, 'Team B must have 10 outfield players');
  assert.ok(sim.ball, 'match must create a ball');
  assert.ok(sim.ball.owner, 'kickoff must assign initial possession');
  console.log('PASS FutRaça playable foundation: manual team, 22 players, ball and kickoff');
})().catch((error) => {
  console.error(error);
  process.exit(1);
});
