// MERCY 2.5D — LEVEL DATA: Act I "The Burning Valley" (Valcorvo, Holy Thursday night, 1300).
// A level is a plain data object. world.js builds the path graph, forks, road strips and scatter from it;
// game.js reads the start, spawns, pickups, shrines (= checkpoints), NPCs, the ambush and the boss trigger.
// Hand-placed set dressing (houses, the chapel, the pyre) is a dresser function in world.js named by `dresser`.
// How to write a new level: docs/level-authoring.md.
(function () {
  "use strict";
  const LEVELS = window.LEVELS = window.LEVELS || {};
  // the pyre ring: 240 points on a circle, walked clockwise
  const ring = []; for (let i = 0; i <= 240; i++) { const th = -i / 240 * Math.PI * 2; ring.push([-42 + 18 * Math.cos(th), -300 + 18 * Math.sin(th), 0]); }

  LEVELS.act1 = {
    id: "act1", title: "I. The Burning Valley", dresser: "act1", seed: 7,
    start: { br: "road", s: 3, name: "the road" },
    // the parish church of Valcorvo: the prologue ends at its west door, so the outdoor level opens on its facade (world.js placeChurch)
    church: { br: "road", s: -1.2, nave: 20, width: 8 },

    // ---- path graph: [x, z, y] control points; corners are rounded with radius r (default 6) ----
    // meta.name = area title card, meta.music = music zone cue, meta.paved = cobbles (village) instead of packed earth
    branches: [
      { id: "road", pts: [[0, 0, 0], [30, 0, .3], [62, 0, 0], [96, 0, 0], [96, -26, 0], [60, -26, 0]], meta: { name: "The Burning Road", music: "road", paved: 1 } },
      { id: "lane", pts: [[60, -26, 0], [14, -26, 0], [14, -104, 0]], meta: { name: "Lane of the Smiths", music: "lane", paved: 1 } },
      { id: "orchard", pts: [[60, -26, 0], [50, -36, .2], [48, -50, .6], [48, -84, .3], [24, -98, 0], [14, -104, 0]], meta: { name: "The Orchard Walk", music: "orchard" } },
      { id: "chapel", pts: [[14, -104, 0], [14, -160, 0], [-24, -160, 0], [-24, -178, 0]], meta: { name: "Square of St Lucy", music: "chapel", paved: 1 } },
      { id: "ridge", pts: [[-24, -178, 0], [-24, -194, 2.2], [-26, -214, 6], [-26, -236, 7], [-24, -252, 3.5], [-24, -266, 0]], r: 8, meta: { name: "The Gallows Ridge", music: "ridge" } },
      { id: "hollow", pts: [[-24, -178, 0], [-12, -188, -1], [-6, -200, -3.5], [-6, -240, -4], [-14, -256, -1.5], [-24, -266, 0]], r: 7, meta: { name: "The Hollow of Tenebrae", music: "hollow" } },
      { id: "gate", pts: [[-24, -266, 0], [-24, -300, 0]], meta: { name: "The Pyre Gate", music: "gate" } },
      { id: "ring", pts: ring, raw: 1, loop: 1, meta: { name: "The Pyre of Malacoda", music: "tension" } },
      { id: "calvary", pts: [[-24, -300, 0], [-24, -330, 1.5], [-20, -350, 4.2], [-10, -366, 6.5], [-6, -372, 6.8]], r: 8, meta: { name: "Calvary at Dawn", music: "dawn" } },
    ],
    // a link joins the END of the first branch to the START of the second (walking back works automatically)
    links: [["road", "lane"], ["road", "orchard"], ["lane", "chapel"], ["orchard", "chapel"], ["chapel", "ridge"], ["chapel", "hollow"],
      ["ridge", "gate"], ["hollow", "gate"], ["gate", "ring"], ["ring", "calvary"], ["ring", "ring"]],
    // forks: at the end of `br` the player keeps walking for the main way, or holds ↓ (side 1) / ↑ (side -1) for `alt`.
    // Each fork gets a signpost + lamp before the split and a lantern at the mouth of the side way.
    forks: [{ br: "road", alt: "orchard", side: 1 }, { br: "chapel", alt: "hollow", side: 1 }, { br: "ring", alt: "ring", side: -1 }],

    // ---- population: s = metres along the branch ----
    spawns: {
      road: { cultist: [30, 94, 128], hound: [50, 54], firebrand: [74], imp: [112] },
      lane: { cultist: [14, 62], firebrand: [32], imp: [48], puglin: [78], hound: [96, 99] },
      orchard: { hound: [16, 19], imp: [36, 86], puglin: [58], cultist: [74] },
      chapel: { cultist: [72], imp: [86], firebrand: [98] },
      ridge: { imp: [16, 34, 64], firebrand: [52], cultist: [80] },
      hollow: { puglin: [22], hound: [40, 43], cultist: [62], imp: [80], firebrand: [92] },
    },
    pickups: {
      road: { ave: [16, 38, 62, 88, 116, 138], flask: [100] },
      lane: { ave: [22, 44, 70, 106], bread: [56] },
      orchard: { ave: [8, 28, 44, 66, 84, 96], flask: [70] },
      chapel: { ave: [60, 80, 102], flask: [10] },
      ridge: { ave: [10, 28, 58, 74, 88] },
      hollow: { ave: [10, 30, 56, 70, 96], bread: [50] },
      gate: { flask: [20], bread: [24] },
    },
    // one reward per side way (rosary beads)
    beads: [{ br: "lane", s: 88, id: "coral", lat: -1.4 }, { br: "orchard", s: 50, id: "amber", lat: -1.2 }, { br: "ridge", s: 47, id: "jet", y: 1.4 }, { br: "hollow", s: 46, id: "bone", lat: -1.3 }],
    // shrines are the checkpoints (pray there to rest, refill flasks, wake there after death). s may be a fraction of the branch ("55%")
    shrines: [{ br: "road", s: 5, name: "the wayside cross" }, { br: "road", s: "55%", name: "the smithy shrine" }, { br: "lane", s: 8, name: "the smiths' Madonna" },
      { br: "orchard", s: 8, name: "the orchard cross" }, { br: "chapel", s: 8, name: "St Lucy's door" }, { br: "ridge", s: 8, name: "the gallows cross" },
      { br: "hollow", s: 8, name: "the hermit's cross" }, { br: "gate", s: 12, name: "the pyre gate" }],
    npcs: [{ key: "widow", h: 1.7, br: "road", s: 6.2, lat: -2.2, f: -1, kneel: 1 }],
    // the ambush in the square: triggered between trig[0]..trig[1], fought between a..b, waves of [kind, s]
    ambush: { br: "chapel", trig: [24, 40], a: 14, b: 52, music: "ave", musicUntil: 50,
      waves: [[["cultist", 50], ["cultist", 16]], [["firebrand", 50], ["hound", 16], ["hound", 48]], [["puglin", 50], ["imp", 18], ["cultist", 16]]],
      reward: [{ br: "chapel", s: 33, kind: "pater", lat: -1 }, { br: "chapel", s: 36, kind: "bead", id: "crystal", lat: -1 }], checkpoint: { br: "chapel", s: 33 } },
    // the act boss: entering `br` starts it; it spawns `ahead` metres in front of the player
    boss: { br: "ring", kind: "boss", ahead: 45 },
    finale: { br: "calvary", fromEnd: 4 },
    // [world r5] hidden fork rewards (Castlevania secrets): one on each SIDE way, tucked on the far verge behind cover, a lit
    // lantern to strike. world.js dresses the nook (kind), breakables.js makes the lantern and spills `drops` when it breaks.
    // orchard: a roadside edicola (stone shrine with a votive lamp) among the olive terraces; hollow: a hermit's cache in the rocks.
    secrets: [
      { br: "orchard", s: 56, lat: -2.1, kind: "shrine", drops: ["ave", "ave", { kind: "bead", id: "amber" }, "ave", "flask"] },
      { br: "hollow", s: 57, lat: -2.1, kind: "cache", drops: ["bread", "ave", { kind: "bead", id: "bone" }, "ave", "flask"] },
    ],
    // scatter density multipliers for the generic vegetation / rock passes (1 = as authored; QUAL presets still apply)
    props: { trees: 1, scatter: 1 },
  };
  // the level to build: ?level=<id>, default act1
  const q = /[?&]level=([\w-]+)/.exec(location.search);
  window.LEVEL = LEVELS[q && LEVELS[q[1]] ? q[1] : "act1"];
})();
