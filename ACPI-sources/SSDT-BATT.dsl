/*
 * SSDT-BATT — Clevo NL5xCU (Machcreator-A), batterie native VirtualSMC (SMCBatteryManager)
 *
 * Les registres batterie de l'EC sont dans une région SystemMemory (0xFE700100),
 * lisible à tout moment : pas besoin d'ECEnabler. Le DSDT conditionne pourtant
 * _STA/_BIF/_BST/_PSR à EC.ECOK, qui ne passe à 1 qu'au _REG de l'EC. Résultat :
 * SMCBatteryManager lit des valeurs invalides au démarrage et ne les relit jamais.
 * Sous Darwin, on lit donc directement les champs.
 *
 * Renommages requis dans config.plist (ACPI > Patch, TableSignature DSDT, Count 1) :
 *   Base \_SB.BAT0 : _STA -> XSTA, _BIF -> XBIF, _BST -> XBST
 *   Base \_SB.AC   : _PSR -> XPSR
 *   ADJP (Method 1 arg Serialized) -> XDJP : ADJP limite les P-states via
 *   PR00._PSS, absent sous macOS (XCPM) ; l'erreur faisait avorter _Q16 (secteur).
 */
DefinitionBlock ("", "SSDT", 2, "THYM", "BATT", 0x00001000)
{
    External (_SB_.AC__, DeviceObj)
    External (_SB_.AC__.ACFG, IntObj)
    External (_SB_.AC__.XPSR, MethodObj)
    External (_SB_.AC__.XDJP, MethodObj)    // 1 Arguments
    External (_SB_.BAT0, DeviceObj)
    External (_SB_.BAT0.PBIF, PkgObj)
    External (_SB_.BAT0.PBST, PkgObj)
    External (_SB_.BAT0.BFCC, IntObj)
    External (_SB_.PCI0.LPCB.EC__.BFC0, FieldUnitObj)
    External (_SB_.BAT0.UPBI, MethodObj)
    External (_SB_.BAT0.UPBS, MethodObj)
    External (_SB_.BAT0.XBIF, MethodObj)
    External (_SB_.BAT0.XBST, MethodObj)
    External (_SB_.BAT0.XSTA, MethodObj)
    External (_SB_.PCI0.LPCB.EC__.ADP_, FieldUnitObj)
    External (_SB_.PCI0.LPCB.EC__.BAT0, FieldUnitObj)

    Scope (\_SB.AC)
    {
        Method (_PSR, 0, NotSerialized)
        {
            If (_OSI ("Darwin"))
            {
                ACFG = \_SB.PCI0.LPCB.EC.ADP
                Return (ACFG)
            }

            Return (XPSR ())
        }

        Method (ADJP, 1, Serialized)
        {
            If (_OSI ("Darwin"))
            {
                Return (Zero)
            }

            Return (XDJP (Arg0))
        }
    }

    Scope (\_SB.BAT0)
    {
        Name (LRCP, Zero)  // dernière capacité restante renvoyée
        Name (LSTB, Zero)  // dernier état renvoyé (bit0 décharge, bit1 charge)

        Method (_STA, 0, NotSerialized)
        {
            If (_OSI ("Darwin"))
            {
                If (\_SB.PCI0.LPCB.EC.BAT0)
                {
                    Return (0x1F)
                }

                Return (0x0F)
            }

            Return (XSTA ())
        }

        Method (_BIF, 0, NotSerialized)
        {
            If (_OSI ("Darwin"))
            {
                UPBI ()
                Return (PBIF)
            }

            Return (XBIF ())
        }

        Method (_BST, 0, NotSerialized)
        {
            If (_OSI ("Darwin"))
            {
                // UPBS s'appuie sur AC.ACFG, mis à jour seulement par _PSR : on le rafraîchit ici
                \_SB.AC.ACFG = \_SB.PCI0.LPCB.EC.ADP
                // UPBS envoie Notify (BAT0, 0x81) dès que BFCC != EC.BFC0. Or UPBI met dans
                // BFCC une capacité corrigée (BTLN), donc toujours différente : chaque _BST
                // relançait SMCBatteryManager -> boucle infinie de notifications (gel).
                BFCC = \_SB.PCI0.LPCB.EC.BFC0
                UPBS ()
                // Filtre anti-incohérence : la jauge de l'EC (et les corrections du BIOS)
                // peuvent faire REMONTER la capacité restante en décharge, ou la faire
                // baisser en charge. On ne laisse jamais la capacité monter quand la
                // batterie se décharge, ni descendre quand elle charge.
                Local0 = DerefOf (PBST [Zero])
                Local2 = DerefOf (PBST [0x02])
                If ((LRCP && (Local2 != 0xFFFFFFFF)))
                {
                    If (((Local0 & One) && (Local2 > LRCP)))
                    {
                        Local2 = LRCP
                    }
                    ElseIf (((Local0 & 0x02) && (LSTB & 0x02) && (Local2 < LRCP)))
                    {
                        Local2 = LRCP
                    }
                }

                If ((Local2 != 0xFFFFFFFF))
                {
                    LRCP = Local2
                }

                LSTB = Local0
                PBST [0x02] = Local2
                Return (PBST)
            }

            Return (XBST ())
        }
    }
}
