// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

.pragma library

// Competitions with a table that ESPN keeps up to date, as [code, name] by country or region.
// To see if another one works, open API + code + "/standings" (standings.js) in a browser and
// check its season: ESPN still answers for many it no longer updates.
const REGIONS = [
    { name: "England", leagues: [
        ["eng.1", "Premier League"], ["eng.2", "Championship"], ["eng.3", "League One"], ["eng.4", "League Two"],
        ["eng.5", "National League"], ["eng.w.1", "Women's Super League"], ["eng.trophy", "EFL Trophy"],
        ["eng.w.league_cup", "WSL Players Cup"]] },
    { name: "Spain", leagues: [["esp.1", "LaLiga"], ["esp.2", "LaLiga 2"], ["esp.w.1", "Liga F (women)"]] },
    { name: "Italy", leagues: [["ita.1", "Serie A"], ["ita.2", "Serie B"]] },
    { name: "Germany", leagues: [["ger.1", "Bundesliga"], ["ger.2", "2. Bundesliga"]] },
    { name: "France", leagues: [["fra.1", "Ligue 1"], ["fra.2", "Ligue 2"], ["fra.w.1", "Première Ligue (women)"]] },
    { name: "Netherlands", leagues: [
        ["ned.1", "Eredivisie"], ["ned.2", "Keuken Kampioen Divisie"], ["ned.w.1", "Vrouwen Eredivisie"]] },
    { name: "Portugal", leagues: [["por.1", "Primeira Liga"]] },
    { name: "Argentina", leagues: [["arg.1", "Liga Profesional"], ["arg.2", "Primera Nacional"], ["arg.3", "Primera B"]] },
    { name: "Australia", leagues: [["aus.1", "A-League Men"], ["aus.w.1", "A-League Women"]] },
    { name: "Austria", leagues: [["aut.1", "Austrian Bundesliga"]] },
    { name: "Belgium", leagues: [["bel.1", "Pro League"]] },
    { name: "Bolivia", leagues: [["bol.1", "Liga Profesional Boliviana"], ["bol.copa", "Copa Bolivia"]] },
    { name: "Brazil", leagues: [
        ["bra.1", "Brasileirão Série A"], ["bra.2", "Brasileirão Série B"], ["bra.camp.carioca", "Campeonato Carioca"],
        ["bra.camp.mineiro", "Campeonato Mineiro"], ["bra.camp.paulista", "Campeonato Paulista"]] },
    { name: "Canada", leagues: [["can.w.nsl", "Northern Super League (women)"]] },
    { name: "Chile", leagues: [["chi.1", "Primera División de Chile"], ["chi.copa_chi", "Copa Chile"]] },
    { name: "China", leagues: [["chn.1", "Chinese Super League"]] },
    { name: "Colombia", leagues: [["col.1", "Primera A"], ["col.copa", "Copa Colombia"]] },
    { name: "Costa Rica", leagues: [["crc.1", "Primera División de Costa Rica"]] },
    { name: "Denmark", leagues: [["den.1", "Superliga"]] },
    { name: "Ecuador", leagues: [["ecu.1", "LigaPro"]] },
    { name: "El Salvador", leagues: [["slv.1", "Primera División de El Salvador"]] },
    { name: "Greece", leagues: [["gre.1", "Super League Greece"]] },
    { name: "Guatemala", leagues: [["gua.1", "Liga Nacional de Guatemala"]] },
    { name: "Honduras", leagues: [["hon.1", "Liga Nacional de Honduras"]] },
    { name: "India", leagues: [["ind.1", "Indian Super League"], ["ind.2", "Indian Football League"]] },
    { name: "Japan", leagues: [["jpn.1", "J1 League"]] },
    { name: "Mexico", leagues: [
        ["mex.1", "Liga MX"], ["mex.2", "Liga de Expansión MX"], ["mex.w.1", "Liga MX Femenil"]] },
    { name: "Norway", leagues: [["nor.1", "Eliteserien"]] },
    { name: "Paraguay", leagues: [["par.1", "Primera División de Paraguay"]] },
    { name: "Peru", leagues: [["per.1", "Liga 1 Perú"]] },
    { name: "Russia", leagues: [["rus.1", "Russian Premier League"]] },
    { name: "Saudi Arabia", leagues: [["ksa.1", "Saudi Pro League"]] },
    { name: "Scotland", leagues: [
        ["sco.1", "Scottish Premiership"], ["sco.2", "Scottish Championship"], ["sco.cis", "Scottish League Cup"],
        ["sco.challenge", "Scottish Challenge Cup"]] },
    { name: "South Africa", leagues: [["rsa.1", "South African Premiership"]] },
    { name: "Sweden", leagues: [["swe.1", "Allsvenskan"]] },
    { name: "Turkey", leagues: [["tur.1", "Süper Lig"]] },
    { name: "United States", leagues: [
        ["usa.1", "MLS"], ["usa.usl.1", "USL Championship"], ["usa.usl.l1", "USL League One"],
        ["usa.usl.l1.cup", "USL Cup"], ["usa.nwsl", "NWSL (women)"], ["usa.w.usl.1", "USL Super League (women)"]] },
    { name: "Uruguay", leagues: [["uru.1", "Liga AUF Uruguaya"]] },
    { name: "Venezuela", leagues: [["ven.1", "Liga FUTVE"]] },

    { name: "Clubs: Europe", leagues: [
        ["uefa.champions", "Champions League"], ["uefa.europa", "Europa League"],
        ["uefa.europa.conf", "Conference League"], ["uefa.wchampions", "Women's Champions League"]] },
    { name: "Clubs: Americas", leagues: [
        ["conmebol.libertadores", "Copa Libertadores"], ["conmebol.sudamericana", "Copa Sudamericana"],
        ["concacaf.leagues.cup", "Leagues Cup"], ["concacaf.central.american.cup", "Central American Cup"],
        ["concacaf.w.champions_cup", "Concacaf W Champions Cup"]] },
    { name: "Clubs: Africa and Asia", leagues: [
        ["caf.champions", "CAF Champions League"], ["caf.confed", "CAF Confederation Cup"],
        ["afc.champions", "AFC Champions League Elite"], ["afc.cup", "AFC Champions League Two"]] },
    { name: "Clubs: World", leagues: [["fifa.cwc", "Club World Cup"]] },

    { name: "Countries: World", leagues: [
        ["fifa.world", "World Cup"], ["fifa.wwc", "Women's World Cup"],
        ["fifa.worldq.uefa", "World Cup Qualifying Europe"],
        ["fifa.worldq.conmebol", "World Cup Qualifying South America"],
        ["fifa.worldq.concacaf", "World Cup Qualifying North America"],
        ["fifa.worldq.caf", "World Cup Qualifying Africa"], ["fifa.worldq.afc", "World Cup Qualifying Asia"],
        ["fifa.wworldq.uefa", "Women's World Cup Qualifying Europe"],
        ["fifa.olympics", "Olympic Games, men"], ["fifa.w.olympics", "Olympic Games, women"],
        ["fifa.world.u20", "Under-20 World Cup"], ["fifa.world.u17", "Under-17 World Cup"],
        ["fifa.wworld.u17", "Under-17 Women's World Cup"]] },
    { name: "Countries: Europe", leagues: [
        ["uefa.euro", "European Championship"], ["uefa.euroq", "European Championship Qualifying"],
        ["uefa.nations", "Nations League"], ["uefa.weuro", "Women's European Championship"],
        ["uefa.w.nations", "Women's Nations League"], ["uefa.euro_u21", "Under-21 Championship"],
        ["uefa.euro_u21_qual", "Under-21 Championship Qualifying"], ["uefa.euro.u19", "Under-19 Championship"]] },
    { name: "Countries: Americas", leagues: [
        ["conmebol.america", "Copa América"], ["conmebol.america.femenina", "Copa América Femenina"],
        ["concacaf.gold", "Gold Cup"], ["concacaf.w.gold", "W Gold Cup"],
        ["concacaf.nations.league", "Concacaf Nations League"]] },
    { name: "Countries: Africa", leagues: [
        ["caf.nations", "Africa Cup of Nations"], ["caf.nations_qual", "Africa Cup of Nations Qualifying"],
        ["caf.w.nations", "Women's Africa Cup of Nations"], ["caf.championship", "African Nations Championship"],
        ["caf.cosafa", "COSAFA Cup"]] },
    { name: "Countries: Asia", leagues: [
        ["afc.asian.cup", "Asian Cup"], ["afc.cupq", "Asian Cup Qualifying"], ["afc.w.asian.cup", "Women's Asian Cup"],
        ["aff.championship", "ASEAN Championship"], ["afc.saff.championship", "SAFF Championship"],
        ["global.gulf_cup", "Arabian Gulf Cup"]] }
];

// Position in REGIONS of the region with this competition, or -1
function regionOf(code) { return REGIONS.findIndex(r => r.leagues.some(l => l[0] === code)); }
// "" if it isn't in the list
function nameOf(code) { return REGIONS[regionOf(code)]?.leagues.find(l => l[0] === code)[1] ?? ""; }
