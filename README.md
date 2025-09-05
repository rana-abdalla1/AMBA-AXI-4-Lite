# AXI4-Lite Implementation

A complete Verilog implementation of the AMBA AXI4-Lite protocol featuring a master-slave system with an 8-register memory-mapped interface.

## Table of Contents
- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Module Descriptions](#module-descriptions)
- [Signal Descriptions](#signal-descriptions)
- [Design Details](#design-details)
- [Testing](#testing)
- [File Structure](#file-structure)

## Overview

This project implements a complete AXI4-Lite system consisting of:
- **Master Module**: Initiates read/write transactions with change detection
- **Slave Module**: 8-location register file with AXI4-Lite interface
- **Top-level Integration**: Connects master and slave in a 1:1 configuration
- **Comprehensive Testbench**: Validates all functionality

The implementation follows ARM's AMBA AXI4-Lite specification for lightweight memory-mapped transactions.

## Features

- **Complete AXI4-Lite Protocol**: All 5 channels (AW, W, B, AR, R)
- **8-Register File**: 32-bit registers with byte-enable support
- **Change Detection**: Master automatically triggers transactions on input changes
- **Word-Aligned Addressing**: Standard 32-bit word addressing (0x00, 0x04, 0x08, ...)
- **Byte-Level Writes**: Individual byte enable control via WSTRB
- **Full Handshaking**: Proper VALID/READY protocol implementation
- **Reset Handling**: Asynchronous reset with proper initialization
- **Comprehensive Testing**: Full testbench with register file validation

## Architecture

```
┌─────────────────┐    AXI4-Lite Bus    ┌─────────────────┐
│                 │                      │                 │
│  AXI4-Lite      │◄────────────────────►│  AXI4-Lite      │
│  Master         │                      │  Slave          │
│                 │                      │  (8 Registers)  │
│                 │                      │                 │
└─────────────────┘                      └─────────────────┘
         ▲                                         │
         │                                         │
    External Inputs                         Register File
    (Change Detection)                      [0x00 - 0x1C]
```

## Module Descriptions

### AXI4-Lite Master (`axi4_lite_master`)
- **Purpose**: Initiates AXI4-Lite transactions when external inputs change
- **Key Features**:
  - Automatic change detection on all input signals
  - Handles write address, write data, and read address channels
  - Manages transaction busy states
  - Saves read responses for external access

### AXI4-Lite Slave (`axi4_lite_slave`) 
- **Purpose**: Implements 8-location register file with AXI4-Lite interface
- **Key Features**:
  - 8 × 32-bit registers (addresses 0x00 to 0x1C)
  - Byte-enable support for partial writes
  - Address decoding using bits [4:2]
  - Proper write transaction ordering (address + data before response)

### Top-Level (`axi4_lite`)
- **Purpose**: Integrates master and slave modules
- **Key Features**:
  - 1:1 master-slave connection
  - External interface for driving master
  - Internal AXI4-Lite bus implementation

## Signal Descriptions

### External Interface (Top-Level)
| Signal | Direction | Width | Description |
|--------|-----------|-------|-------------|
| `aclk` | Input | 1 | AXI clock |
| `aresetn` | Input | 1 | AXI reset (active low) |
| `ext_awaddr_in` | Input | 32 | Write address from external |
| `ext_awprot_in` | Input | 3 | Write protection type |
| `ext_wdata_in` | Input | 32 | Write data from external |
| `ext_wstrb_in` | Input | 4 | Write byte enables |
| `ext_araddr_in` | Input | 32 | Read address from external |
| `ext_arprot_in` | Input | 3 | Read protection type |

### AXI4-Lite Bus Signals

#### Write Address Channel (AW)
- `awaddr` - Write address
- `awprot` - Protection type  
- `awvalid` - Address valid
- `awready` - Address ready

#### Write Data Channel (W)
- `wdata` - Write data
- `wstrb` - Write strobes (byte enables)
- `wvalid` - Data valid
- `wready` - Data ready

#### Write Response Channel (B)
- `bresp` - Write response
- `bvalid` - Response valid
- `bready` - Response ready

#### Read Address Channel (AR)
- `araddr` - Read address
- `arprot` - Protection type
- `arvalid` - Address valid  
- `arready` - Address ready

#### Read Data Channel (R)
- `rdata` - Read data
- `rresp` - Read response
- `rvalid` - Data valid
- `rready` - Data ready

## Design Details

### Change Detection Mechanism
The master uses a sophisticated change detection system:

```verilog
// Previous values stored for comparison
reg [31:0] awaddr_in_q, wdata_in_q, araddr_in_q;

// Detect changes to trigger transactions
wire start_write = (awaddr_in_q != awaddr_in) || 
                   (wdata_in_q != wdata_in) || ...;
```

**Unique Reset Values**: Each signal gets a unique reset value to ensure the first transaction is always detected as a change.

### Address Decoding
Register selection uses address bits [4:2]:

```verilog
wire [2:0] reg_addr = addr[4:2];
// 0x00 -> reg 0, 0x04 -> reg 1, ..., 0x1C -> reg 7
```

### Byte-Enable Support
Partial writes supported via write strobes:

```verilog
if (wstrb[0]) register_file[addr][7:0]   <= wdata[7:0];   // Byte 0
if (wstrb[1]) register_file[addr][15:8]  <= wdata[15:8];  // Byte 1
if (wstrb[2]) register_file[addr][23:16] <= wdata[23:16]; // Byte 2  
if (wstrb[3]) register_file[addr][31:24] <= wdata[31:24]; // Byte 3
```

### Transaction Ordering
The slave enforces proper AXI4-Lite write ordering:
1. Address and Data phases can occur in any order
2. Response phase only starts after both are complete
3. Busy flags prevent overlapping transactions

## Testing

### Testbench Features
- **Comprehensive Tasks**: `do_write()` and `do_read()` for easy testing
- **Protocol Monitoring**: Detailed logging of all handshakes
- **Error Detection**: Automatic payload and response checking
- **Progress Tracking**: Cycle-accurate timing information

### Test Scenarios
1. **Basic Functionality**: Write and read each register
2. **Data Persistence**: Verify data remains after other operations
3. **Partial Writes**: Test byte-enable functionality
4. **Address Decoding**: Validate correct register selection
5. **Protocol Compliance**: Check all handshake sequences


## File Structure

```
AMBA-AXI-4-Lite/
├── src/
│   ├── AXI4_Lite_Master.v     # Master module
│   ├── AXI4_Lite_Slave.v      # Slave module with register file
│   └── AXI4_Lite.v            # Top-level integration
├── tb/
│   └── AXI4_Lite_Test.v       # Comprehensive testbench
├── work/                      # ModelSim compiled libraries
└── README.md                  # This documentation
```


---


