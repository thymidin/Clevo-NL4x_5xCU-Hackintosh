/*
 * Intel ACPI Component Architecture
 * AML/ASL+ Disassembler version 20230628 (64-bit version)
 * Copyright (c) 2000 - 2023 Intel Corporation
 * 
 * Disassembling to symbolic ASL+ operators
 *
 * Disassembly of SSDT-Bridge.aml, Sun Nov 29 17:13:22 2026
 *
 * Original Table Header:
 *     Signature        "SSDT"
 *     Length           0x00000062 (98)
 *     Revision         0x02
 *     Checksum         0xF7
 *     OEM ID           "CORP"
 *     OEM Table ID     "PCIBRG"
 *     OEM Revision     0x00000000 (0)
 *     Compiler ID      "INTL"
 *     Compiler Version 0x20200925 (538970405)
 */
DefinitionBlock ("", "SSDT", 2, "CORP", "PCIBRG", 0x00000000)
{
    External (_SB_.PCI0, DeviceObj)

    Scope (\_SB.PCI0)
    {
        Device (THER)
        {
            Name (_ADR, 0x00120000)  // _ADR: Address
        }

        Device (FLCT)
        {
            Name (_ADR, 0x001F0005)  // _ADR: Address
        }
    }
}

