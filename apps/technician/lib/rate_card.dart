// Public Bengaluru service-price references reviewed on 27 Sep 2026:
// Urban Company: https://www.urbancompany.com/bangalore-electricians/
// NoBroker: https://www.nobroker.in/electrician-services
// Havells REO official price list: https://havellspowerplus.havells.com/NotificationUpload/268_flashAttachment.pdf
// Polycab wire product reference: https://polycab.com/etira-house-wires-fr-15-sq-mm-90-meters-copper-yellow/c-5016/p-54526
// These are benchmarks, not a claim that every listing separates labour and parts
// the same way. Material prices must be confirmed for the chosen make/model.

class ElectricalRepairAction {
  const ElectricalRepairAction({
    required this.id,
    required this.name,
    required this.serviceCharge,
    this.partPrice,
    this.partLabel = 'No replacement part',
    this.unitLabel = 'per job',
    this.suggested = false,
    this.note,
  });

  final String id;
  final String name;
  final int serviceCharge;
  final int? partPrice;
  final String partLabel;
  final String unitLabel;
  final bool suggested;
  final String? note;
}

class ElectricalDiagnosis {
  const ElectricalDiagnosis(this.name, this.actions);

  final String name;
  final List<ElectricalRepairAction> actions;
}

class ElectricalProblem {
  const ElectricalProblem(this.name, this.diagnoses);

  final String name;
  final List<ElectricalDiagnosis> diagnoses;
}

const _switchReplace = ElectricalRepairAction(
  id: 'replace_6a_switch',
  name: 'Replace one 6A switch',
  serviceCharge: 80,
  partPrice: 30,
  partLabel: 'Havells REO 6A one-way switch (reference MRP)',
  suggested: true,
  note: 'Use the matching switch rating and series; price changes by brand and model.',
);

const _socketReplace = ElectricalRepairAction(
  id: 'replace_6a_socket',
  name: 'Replace one 6A socket',
  serviceCharge: 80,
  partPrice: 63,
  partLabel: 'Havells REO Bliss 6A shuttered socket (reference list price)',
  suggested: true,
  note: 'Use the correct socket rating and series; 16A and combined sockets cost more.',
);

const _mcbReplace = ElectricalRepairAction(
  id: 'replace_sp_mcb',
  name: 'Replace matching single-pole MCB (up to 32A)',
  serviceCharge: 145,
  partPrice: 157,
  partLabel: 'Havells REO 32A SP MCB (reference list price)',
  suggested: true,
  note: 'The technician must match the installed rating and curve. ₹157 is the published list-price reference for one Havells REO 32A SP model, not a universal MCB price.',
);

const _internalWire = ElectricalRepairAction(
  id: 'replace_internal_wire_5m',
  name: 'Replace internal wire (per 5m)',
  serviceCharge: 220,
  partPrice: 310,
  partLabel: 'Polycab 1.5 sq mm wire, 5m reference MRP',
  unitLabel: 'per 5m',
  suggested: true,
  note: '₹310 is prorated from a 90m coil. Confirm conductor size from the circuit load and measure the actual length before quoting.',
);

const _connectionRepair = ElectricalRepairAction(
  id: 'repair_connection',
  name: 'Repair and retighten the identified connection',
  serviceCharge: 120,
  suggested: true,
  note: 'Base service charge; replacement terminals or other parts are added only if needed.',
);

const _externalWireClips = ElectricalRepairAction(
  id: 'replace_external_wire_clips_5m',
  name: 'Replace external wire with clips (per 5m)',
  serviceCharge: 115,
  partPrice: 310,
  partLabel: 'Polycab 1.5 sq mm wire, 5m reference MRP',
  unitLabel: 'per 5m',
  suggested: true,
  note: 'Reference wire price only; confirm correct wire size and measured length.',
);

const _externalWireCasing = ElectricalRepairAction(
  id: 'replace_external_wire_casing_5m',
  name: 'Replace external wire with casing (per 5m)',
  serviceCharge: 245,
  partPrice: 310,
  partLabel: 'Polycab 1.5 sq mm wire, 5m reference MRP',
  unitLabel: 'per 5m',
  suggested: true,
  note: 'Casing material is not included; add its actual store price if required. Confirm correct wire size and length.',
);

const _switchboardRepair = ElectricalRepairAction(
  id: 'repair_switchboard',
  name: 'Repair existing switchboard connection',
  serviceCharge: 120,
  suggested: true,
  note: 'Base service charge for repair; replacement modules or plate are quoted separately.',
);

const _mcbTerminalRepair = ElectricalRepairAction(
  id: 'repair_mcb_terminal',
  name: 'Repair and retighten MCB terminal',
  serviceCharge: 120,
  suggested: true,
);

const _loadCheck = ElectricalRepairAction(
  id: 'load_check',
  name: 'Check circuit load and explain the cause',
  serviceCharge: 0,
  suggested: true,
  note: 'Included in the single ₹149 inspection fee; do not charge this again.',
);

const _fanRegulator = ElectricalRepairAction(
  id: 'replace_fan_regulator',
  name: 'Replace one standard fan regulator',
  serviceCharge: 99,
  partPrice: 265,
  partLabel: 'Havells 1-module regulator (current online reference price)',
  suggested: true,
  note: 'Reference price for one model; price varies by regulator type and series.',
);

const _fanCapacitor = ElectricalRepairAction(
  id: 'replace_fan_capacitor',
  name: 'Replace fan capacitor (2.5 MFD reference)',
  serviceCharge: 80,
  partPrice: 25,
  partLabel: 'Havells 2.5 MFD capacitor (supplier listing reference)',
  suggested: true,
  note: 'Confirm the capacitor rating printed on the fan before replacement.',
);

const _fanRepair = ElectricalRepairAction(
  id: 'fan_repair_diagnosis',
  name: 'Fan motor or mechanical repair',
  serviceCharge: 179,
  note: 'Starting service charge. Motor, bearing, or other replacement parts are quoted after diagnosis.',
);

const _holderReplace = ElectricalRepairAction(
  id: 'replace_light_holder',
  name: 'Replace one bulb / tube-light holder',
  serviceCharge: 99,
  partPrice: null,
  partLabel: 'Enter actual holder price from the selected store item',
  suggested: true,
);

const _doorbellButton = ElectricalRepairAction(
  id: 'replace_bell_button',
  name: 'Replace one bell-push switch',
  serviceCharge: 80,
  partPrice: 61,
  partLabel: 'Havells REO Bliss 6A bell-push switch (reference list price)',
  suggested: true,
);

const _doorbellUnit = ElectricalRepairAction(
  id: 'replace_doorbell_unit',
  name: 'Replace wired doorbell unit',
  serviceCharge: 145,
  partPrice: 214,
  partLabel: 'Orient doorbell starting price reference',
  suggested: true,
  note: 'Choose the actual chime model before sending the estimate.',
);

const _mainBoardReplace = ElectricalRepairAction(
  id: 'replace_main_board',
  name: 'Replace main board / distribution board',
  serviceCharge: 279,
  partPrice: null,
  partLabel: 'Enter actual board and component price from store quote',
  suggested: true,
  note: 'Service charge starts at ₹279; board, MCB count, and wiring materials vary by scope.',
);

final fixoraElectricalProblems = <ElectricalProblem>[
  ElectricalProblem('Switchboard / switch not working or sparking', [
    ElectricalDiagnosis('Faulty switch or button', [
      _switchReplace,
      _switchboardRepair.copyWithForRateCard(
        name: 'Repair damaged switchboard plate / mounting',
        serviceCharge: 149,
        partPrice: null,
        partLabel: 'Enter actual plate price if replacement is needed',
        suggested: false,
      ),
    ]),
    ElectricalDiagnosis('Loose or burnt terminal', [
      _connectionRepair,
      _switchReplace.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the switch itself is heat-damaged.',
      ),
    ]),
    ElectricalDiagnosis('Burnt wire behind the board', [
      _internalWire,
      _switchReplace.copyWithForRateCard(
        suggested: false,
        note: 'Add only if heat damaged the switch as well.',
      ),
    ]),
  ]),
  ElectricalProblem('MCB trips repeatedly or will not reset', [
    ElectricalDiagnosis('MCB is burnt or mechanically failed', [
      _mcbReplace,
      _mcbTerminalRepair.copyWithForRateCard(
        suggested: false,
        note: 'Add only if inspection also finds a loose or damaged terminal.',
      ),
    ]),
    ElectricalDiagnosis('Circuit is overloaded', [
      _loadCheck,
      _internalWire.copyWithForRateCard(
        id: 'add_dedicated_circuit',
        name: 'Add a correctly sized dedicated circuit (per 5m)',
        suggested: false,
        note:
            'Only quote after confirming the load and required conductor size.',
      ),
    ]),
    ElectricalDiagnosis('Short circuit or damaged wiring', [
      _internalWire,
      _externalWireCasing.copyWithForRateCard(
        suggested: false,
        note:
            'Use only if the repair route is external and casing is required.',
      ),
    ]),
    ElectricalDiagnosis('Loose connection at the MCB', [
      _mcbTerminalRepair,
      _mcbReplace.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the MCB fails testing or is heat-damaged.',
      ),
    ]),
  ]),
  ElectricalProblem('Socket not working, hot, or sparking', [
    ElectricalDiagnosis('Socket has failed', [
      _socketReplace,
      _switchboardRepair.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the socket mounting or board is also damaged.',
      ),
    ]),
    ElectricalDiagnosis('Loose or burnt socket terminal', [
      _connectionRepair,
      _socketReplace.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the socket itself is heat-damaged.',
      ),
    ]),
    ElectricalDiagnosis('Damaged supply wire', [
      _internalWire,
      _externalWireClips.copyWithForRateCard(
        suggested: false,
        note: 'Use only if the route is external and does not need casing.',
      ),
    ]),
  ]),
  ElectricalProblem('No power in one room or circuit', [
    ElectricalDiagnosis('Loose neutral or connection', [
      _connectionRepair,
      _internalWire.copyWithForRateCard(
        suggested: false,
        note: 'Add only if testing shows a damaged conductor.',
      ),
    ]),
    ElectricalDiagnosis('MCB tripped but passes testing', [
      _loadCheck,
      _mcbTerminalRepair.copyWithForRateCard(
        suggested: false,
        note: 'Add only if a terminal is found loose.',
      ),
    ]),
    ElectricalDiagnosis('MCB is faulty', [
      _mcbReplace,
      _mcbTerminalRepair.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the terminal also needs repair.',
      ),
    ]),
    ElectricalDiagnosis('Broken or burnt conductor', [
      _internalWire,
      _externalWireCasing.copyWithForRateCard(
        suggested: false,
        note: 'Use only when an external cased route is required.',
      ),
    ]),
  ]),
  ElectricalProblem('Light flickers or one light is not working', [
    ElectricalDiagnosis('Bulb / tube-light holder has failed', [
      _holderReplace,
      _switchReplace.copyWithForRateCard(
        id: 'replace_light_switch',
        name: 'Replace the controlling 6A switch',
        suggested: false,
        note: 'Add only if the controlling switch also fails testing.',
      ),
    ]),
    ElectricalDiagnosis('Controlling switch has failed', [
      _switchReplace.copyWithForRateCard(
        id: 'replace_light_switch',
        name: 'Replace the controlling 6A switch',
        suggested: true,
      ),
      _holderReplace.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the holder also fails testing.',
      ),
    ]),
    ElectricalDiagnosis('Loose neutral or damaged wire', [
      _connectionRepair,
      _internalWire.copyWithForRateCard(
        suggested: false,
        note: 'Add if the conductor is damaged, not for a loose connection alone.',
      ),
    ]),
  ]),
  ElectricalProblem('Fan is not starting or runs slowly', [
    ElectricalDiagnosis('Fan regulator has failed', [
      _fanRegulator,
      _fanCapacitor.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the capacitor also fails testing.',
      ),
    ]),
    ElectricalDiagnosis('Fan capacitor has failed', [
      _fanCapacitor,
      _fanRegulator.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the regulator also fails testing.',
      ),
    ]),
    ElectricalDiagnosis('Fan motor / bearing fault', [
      _fanRepair,
      _fanCapacitor.copyWithForRateCard(
        suggested: false,
        note: 'Add only if testing also finds a faulty capacitor.',
      ),
    ]),
    ElectricalDiagnosis('Loose supply connection', [
      _connectionRepair,
      _fanRegulator.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the regulator itself is faulty.',
      ),
    ]),
  ]),
  ElectricalProblem('Burning smell, exposed wire, or electric shock', [
    ElectricalDiagnosis('Loose or burnt terminal', [
      _connectionRepair,
      _internalWire.copyWithForRateCard(
        suggested: false,
        note: 'Add if the conductor insulation is also damaged.',
      ),
    ]),
    ElectricalDiagnosis('Damaged insulation / burnt conductor', [
      _internalWire,
      _externalWireCasing.copyWithForRateCard(
        suggested: false,
        note: 'Use only for an external repair route requiring casing.',
      ),
    ]),
    ElectricalDiagnosis('Earth leakage or earthing fault', [
      _loadCheck.copyWithForRateCard(
        id: 'safety_test',
        name: 'Electrical safety and earth-leakage test',
        serviceCharge: 149,
        suggested: true,
        note: 'Inspection/test charge; do not add a second inspection fee.',
      ),
      _internalWire.copyWithForRateCard(
        suggested: false,
        note: 'Add only after the fault location and conductor requirement are confirmed.',
      ),
    ]),
  ]),
  ElectricalProblem('Doorbell does not ring', [
    ElectricalDiagnosis('Bell-push button has failed', [
      _doorbellButton,
      _doorbellUnit.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the chime unit also fails testing.',
      ),
    ]),
    ElectricalDiagnosis('Chime / bell unit has failed', [
      _doorbellUnit,
      _doorbellButton.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the push button also fails testing.',
      ),
    ]),
    ElectricalDiagnosis('Doorbell wire is damaged', [
      _externalWireClips,
      _doorbellButton.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the bell-push is also faulty.',
      ),
    ]),
  ]),
  ElectricalProblem('Main electrical board is hot, buzzing, or damaged', [
    ElectricalDiagnosis('Loose board terminal / busbar connection', [
      _connectionRepair,
      _mcbReplace.copyWithForRateCard(
        suggested: false,
        note: 'Add only if an MCB is also found faulty.',
      ),
    ]),
    ElectricalDiagnosis('One or more MCBs have failed', [
      _mcbReplace,
      _mainBoardReplace.copyWithForRateCard(
        suggested: false,
        note: 'Add only if the board itself is damaged or unsuitable.',
      ),
    ]),
    ElectricalDiagnosis('Board enclosure is heat-damaged', [
      _mainBoardReplace,
      _mcbReplace.copyWithForRateCard(
        suggested: false,
        note: 'Add only for MCBs also confirmed faulty.',
      ),
    ]),
    ElectricalDiagnosis('Circuit overload', [
      _loadCheck,
      _internalWire.copyWithForRateCard(
        id: 'add_board_circuit',
        name: 'Add correctly sized circuit wiring (per 5m)',
        suggested: false,
        note: 'Only after load calculation and conductor sizing.',
      ),
    ]),
  ]),
];

extension on ElectricalRepairAction {
  ElectricalRepairAction copyWithForRateCard({
    String? id,
    String? name,
    int? serviceCharge,
    int? partPrice,
    String? partLabel,
    String? unitLabel,
    bool? suggested,
    String? note,
  }) {
    return ElectricalRepairAction(
      id: id ?? this.id,
      name: name ?? this.name,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      partPrice: partPrice ?? this.partPrice,
      partLabel: partLabel ?? this.partLabel,
      unitLabel: unitLabel ?? this.unitLabel,
      suggested: suggested ?? this.suggested,
      note: note ?? this.note,
    );
  }
}
