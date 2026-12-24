import 'package:example/gallery/entry.dart';
import 'package:example/gallery/remade/agate.dart';
import 'package:example/gallery/remade/alpenglow.dart';
import 'package:example/gallery/remade/apex.dart';
import 'package:example/gallery/remade/arc_light.dart';
import 'package:example/gallery/remade/backwash.dart';
import 'package:example/gallery/remade/banked_turn.dart';
import 'package:example/gallery/remade/beacon.dart';
import 'package:example/gallery/remade/blue_hour.dart';
import 'package:example/gallery/remade/blue_shift.dart';
import 'package:example/gallery/remade/braid.dart';
import 'package:example/gallery/remade/brushed_steel.dart';
import 'package:example/gallery/remade/brushstroke.dart';
import 'package:example/gallery/remade/cinder_cone.dart';
import 'package:example/gallery/remade/comet.dart';
import 'package:example/gallery/remade/contrail.dart';
import 'package:example/gallery/remade/copper_edge.dart';
import 'package:example/gallery/remade/corona.dart';
import 'package:example/gallery/remade/crimson_ridge.dart';
import 'package:example/gallery/remade/cross_light.dart';
import 'package:example/gallery/remade/crossfade.dart';
import 'package:example/gallery/remade/crosswind.dart';
import 'package:example/gallery/remade/dark_lens.dart';
import 'package:example/gallery/remade/daybreak.dart';
import 'package:example/gallery/remade/deep_blue.dart';
import 'package:example/gallery/remade/dune_line.dart';
import 'package:example/gallery/remade/dune_sea.dart';
import 'package:example/gallery/remade/dusk_bank.dart';
import 'package:example/gallery/remade/dust_lane.dart';
import 'package:example/gallery/remade/eddy.dart';
import 'package:example/gallery/remade/ember_drift.dart';
import 'package:example/gallery/remade/ember_sky.dart';
import 'package:example/gallery/remade/filament.dart';
import 'package:example/gallery/remade/first_light.dart';
import 'package:example/gallery/remade/flyby.dart';
import 'package:example/gallery/remade/frost_line.dart';
import 'package:example/gallery/remade/funnel.dart';
import 'package:example/gallery/remade/glide.dart';
import 'package:example/gallery/remade/headland.dart';
import 'package:example/gallery/remade/heatfall.dart';
import 'package:example/gallery/remade/heatwave.dart';
import 'package:example/gallery/remade/jetstream.dart';
import 'package:example/gallery/remade/lake_breeze.dart';
import 'package:example/gallery/remade/lava_lamp.dart';
import 'package:example/gallery/remade/lee_slope.dart';
import 'package:example/gallery/remade/leeward.dart';
import 'package:example/gallery/remade/low_sun.dart';
import 'package:example/gallery/remade/mars_haze.dart';
import 'package:example/gallery/remade/mirror_lake.dart';
import 'package:example/gallery/remade/monolith.dart';
import 'package:example/gallery/remade/moonrise.dart';
import 'package:example/gallery/remade/neon_dunes.dart';
import 'package:example/gallery/remade/night_drive.dart';
import 'package:example/gallery/remade/nucleus.dart';
import 'package:example/gallery/remade/opal.dart';
import 'package:example/gallery/remade/orbit.dart';
import 'package:example/gallery/remade/overexposed.dart';
import 'package:example/gallery/remade/overpass.dart';
import 'package:example/gallery/remade/oxbow.dart';
import 'package:example/gallery/remade/perihelion.dart';
import 'package:example/gallery/remade/petrol.dart';
import 'package:example/gallery/remade/pillars.dart';
import 'package:example/gallery/remade/polar_dawn.dart';
import 'package:example/gallery/remade/quicksilver.dart';
import 'package:example/gallery/remade/red_tide.dart';
import 'package:example/gallery/remade/rimlight.dart';
import 'package:example/gallery/remade/riptide.dart';
import 'package:example/gallery/remade/rose_dunes.dart';
import 'package:example/gallery/remade/sandstorm.dart';
import 'package:example/gallery/remade/searchlight.dart';
import 'package:example/gallery/remade/sickle.dart';
import 'package:example/gallery/remade/sideslip.dart';
import 'package:example/gallery/remade/silver_dust.dart';
import 'package:example/gallery/remade/sirocco.dart';
import 'package:example/gallery/remade/slack_water.dart';
import 'package:example/gallery/remade/solar_bend.dart';
import 'package:example/gallery/remade/spearhead.dart';
import 'package:example/gallery/remade/spectrum.dart';
import 'package:example/gallery/remade/stardust.dart';
import 'package:example/gallery/remade/still_water.dart';
import 'package:example/gallery/remade/storm_eye.dart';
import 'package:example/gallery/remade/stormfront.dart';
import 'package:example/gallery/remade/strata.dart';
import 'package:example/gallery/remade/summit.dart';
import 'package:example/gallery/remade/sunrise_arc.dart';
import 'package:example/gallery/remade/sunspot.dart';
import 'package:example/gallery/remade/sunup.dart';
import 'package:example/gallery/remade/switchback.dart';
import 'package:example/gallery/remade/synapse.dart';
import 'package:example/gallery/remade/thin_air.dart';
import 'package:example/gallery/remade/tidepool.dart';
import 'package:example/gallery/remade/tracer.dart';
import 'package:example/gallery/remade/twin_arcs.dart';
import 'package:example/gallery/remade/vanishing_line.dart';
import 'package:example/gallery/remade/warp.dart';
import 'package:example/gallery/remade/whirlpool.dart';
import 'package:example/gallery/remade/wingtip.dart';
import 'package:mesh/mesh.dart';

/// The examples remade from reference pictures, in the order the pictures
/// were given.
final List<GalleryEntry> remadeEntries = [
  riptideEntry,
  heatfallEntry,
  arcLightEntry,
  duneSeaEntry,
  monolithEntry,
  summitEntry,
  rimlightEntry,
  beaconEntry,
  siroccoEntry,
  alpenglowEntry,
  strataEntry,
  opalEntry,
  petrolEntry,
  quicksilverEntry,
  tidepoolEntry,
  agateEntry,
  nightDriveEntry,
  apexEntry,
  heatwaveEntry,
  filamentEntry,
  daybreakEntry,
  sunupEntry,
  perihelionEntry,
  coronaEntry,
  flybyEntry,
  backwashEntry,
  glideEntry,
  cometEntry,
  contrailEntry,
  crossfadeEntry,
  emberSkyEntry,
  lowSunEntry,
  duskBankEntry,
  leewardEntry,
  tracerEntry,
  vanishingLineEntry,
  blueHourEntry,
  headlandEntry,
  emberDriftEntry,
  spearheadEntry,
  crossLightEntry,
  synapseEntry,
  spectrumEntry,
  lavaLampEntry,
  nucleusEntry,
  solarBendEntry,
  orbitEntry,
  twinArcsEntry,
  darkLensEntry,
  braidEntry,
  stardustEntry,
  switchbackEntry,
  overexposedEntry,
  brushstrokeEntry,
  frostLineEntry,
  polarDawnEntry,
  roseDunesEntry,
  redTideEntry,
  marsHazeEntry,
  crimsonRidgeEntry,
  sunriseArcEntry,
  leeSlopeEntry,
  duneLineEntry,
  cinderConeEntry,
  moonriseEntry,
  stormfrontEntry,
  firstLightEntry,
  sunspotEntry,
  oxbowEntry,
  thinAirEntry,
  jetstreamEntry,
  copperEdgeEntry,
  sideslipEntry,
  crosswindEntry,
  wingtipEntry,
  sickleEntry,
  eddyEntry,
  whirlpoolEntry,
  stormEyeEntry,
  pillarsEntry,
  searchlightEntry,
  funnelEntry,
  deepBlueEntry,
  blueShiftEntry,
  stillWaterEntry,
  slackWaterEntry,
  overpassEntry,
  warpEntry,
  bankedTurnEntry,
  neonDunesEntry,
  mirrorLakeEntry,
  lakeBreezeEntry,
  dustLaneEntry,
  sandstormEntry,
  silverDustEntry,
  brushedSteelEntry,
];

/// The grain of each example in [remadeEntries], by the name of its entry.
const Map<String, OMeshGrain> remadeGrains = {
  'Riptide': riptideGrain,
  'Heatfall': heatfallGrain,
  'Arc Light': arcLightGrain,
  'Dune Sea': duneSeaGrain,
  'Monolith': monolithGrain,
  'Summit': summitGrain,
  'Rimlight': rimlightGrain,
  'Beacon': beaconGrain,
  'Sirocco': siroccoGrain,
  'Alpenglow': alpenglowGrain,
  'Strata': strataGrain,
  'Opal': opalGrain,
  'Petrol': petrolGrain,
  'Quicksilver': quicksilverGrain,
  'Tidepool': tidepoolGrain,
  'Agate': agateGrain,
  'Night Drive': nightDriveGrain,
  'Apex': apexGrain,
  'Heatwave': heatwaveGrain,
  'Filament': filamentGrain,
  'Daybreak': daybreakGrain,
  'Sunup': sunupGrain,
  'Perihelion': perihelionGrain,
  'Corona': coronaGrain,
  'Flyby': flybyGrain,
  'Backwash': backwashGrain,
  'Glide': glideGrain,
  'Comet': cometGrain,
  'Contrail': contrailGrain,
  'Crossfade': crossfadeGrain,
  'Ember Sky': emberSkyGrain,
  'Low Sun': lowSunGrain,
  'Dusk Bank': duskBankGrain,
  'Leeward': leewardGrain,
  'Tracer': tracerGrain,
  'Vanishing Line': vanishingLineGrain,
  'Blue Hour': blueHourGrain,
  'Headland': headlandGrain,
  'Ember Drift': emberDriftGrain,
  'Spearhead': spearheadGrain,
  'Cross Light': crossLightGrain,
  'Synapse': synapseGrain,
  'Spectrum': spectrumGrain,
  'Lava Lamp': lavaLampGrain,
  'Nucleus': nucleusGrain,
  'Solar Bend': solarBendGrain,
  'Orbit': orbitGrain,
  'Twin Arcs': twinArcsGrain,
  'Dark Lens': darkLensGrain,
  'Braid': braidGrain,
  'Stardust': stardustGrain,
  'Switchback': switchbackGrain,
  'Overexposed': overexposedGrain,
  'Brushstroke': brushstrokeGrain,
  'Frost Line': frostLineGrain,
  'Polar Dawn': polarDawnGrain,
  'Rose Dunes': roseDunesGrain,
  'Red Tide': redTideGrain,
  'Mars Haze': marsHazeGrain,
  'Crimson Ridge': crimsonRidgeGrain,
  'Sunrise Arc': sunriseArcGrain,
  'Lee Slope': leeSlopeGrain,
  'Dune Line': duneLineGrain,
  'Cinder Cone': cinderConeGrain,
  'Moonrise': moonriseGrain,
  'Stormfront': stormfrontGrain,
  'First Light': firstLightGrain,
  'Sunspot': sunspotGrain,
  'Oxbow': oxbowGrain,
  'Thin Air': thinAirGrain,
  'Jetstream': jetstreamGrain,
  'Copper Edge': copperEdgeGrain,
  'Sideslip': sideslipGrain,
  'Crosswind': crosswindGrain,
  'Wingtip': wingtipGrain,
  'Sickle': sickleGrain,
  'Eddy': eddyGrain,
  'Whirlpool': whirlpoolGrain,
  'Storm Eye': stormEyeGrain,
  'Pillars': pillarsGrain,
  'Searchlight': searchlightGrain,
  'Funnel': funnelGrain,
  'Deep Blue': deepBlueGrain,
  'Blue Shift': blueShiftGrain,
  'Still Water': stillWaterGrain,
  'Slack Water': slackWaterGrain,
  'Overpass': overpassGrain,
  'Warp': warpGrain,
  'Banked Turn': bankedTurnGrain,
  'Neon Dunes': neonDunesGrain,
  'Mirror Lake': mirrorLakeGrain,
  'Lake Breeze': lakeBreezeGrain,
  'Dust Lane': dustLaneGrain,
  'Sandstorm': sandstormGrain,
  'Silver Dust': silverDustGrain,
  'Brushed Steel': brushedSteelGrain,
};
