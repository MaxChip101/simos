const builtin = @import("builtin");

const common_magic = [2]u64{ 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b };

inline fn readResponse(comptime T: type, ptr: *const ?*T) ?*T {
    return @as(*const volatile ?*T, ptr).*;
}

// Markers & base revision

pub const RequestStartMarker = extern struct {
    marker: [4]u64 = .{ 0xf6b8f4b39de7d1ae, 0xfab91a6940fcb9cf, 0x785c6ed015d3e316, 0x181e920a7852b9d9 },
};

pub const RequestsEndMarker = extern struct {
    marker: [2]u64 = .{ 0xadc0e0531bb10d03, 0x9572709f31764c62 },
};

pub const BaseRevision = extern struct {
    magic: [2]u64 = .{ 0xf9562b2d5c95a6c8, 0x6a7b384944536bdc },
    revision: u64,

    pub fn init(rev: u64) BaseRevision {
        return .{ .revision = rev };
    }

    pub fn isSupported(self: *const BaseRevision) bool {
        return @as(*const volatile u64, &self.revision).* == 0;
    }

    pub fn isLoadedRevisionValid(self: *const BaseRevision) bool {
        return @as(*const volatile u64, &self.magic[1]).* != 0x6a7b384944536bdc;
    }

    pub fn loadedRevision(self: *const BaseRevision) u64 {
        return @as(*const volatile u64, &self.magic[1]).*;
    }
};

pub const Uuid = extern struct {
    a: u32,
    b: u16,
    c: u16,
    d: [8]u8,
};

pub const MediaType = enum(u32) {
    generic = 0,
    optical = 1,
    tftp = 2,
    _,
};

// Misc types

pub const File = extern struct {
    revision: u64,
    address: *anyopaque,
    size: u64,
    path: [*:0]const u8,
    string: ?[*:0]const u8,
    media_type: MediaType,
    unused: u32,
    tftp_ipv4: [4]u8,
    tftp_port: u32,
    partition_index: u32,
    mbr_disk_id: u32,
    gpt_disk_uuid: Uuid,
    gpt_part_uuid: Uuid,
    part_uuid: Uuid,

    pub fn data(self: *const File) []u8 {
        const ptr: [*]u8 = @ptrCast(self.address);
        return ptr[0..self.size];
    }
};

// Bootloader info

pub const BootloaderInfoResponse = extern struct {
    revision: u64,
    name: [*:0]const u8,
    version: [*:0]const u8,
};

pub const BootloaderInfoRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0xf55038d8e2a1202f, 0x279426fcf5f59740 },
    revision: u64 = 0,
    response_ptr: ?*BootloaderInfoResponse = null,

    pub fn response(self: *const BootloaderInfoRequest) ?*BootloaderInfoResponse {
        return readResponse(BootloaderInfoResponse, &self.response_ptr);
    }
};

// Executable command line

pub const ExecutableCmdlineResponse = extern struct {
    revision: u64,
    cmdline: [*:0]const u8,
};

pub const ExecutableCmdlineRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x4b161536e598651e, 0xb390ad4a2f1f303a },
    revision: u64 = 0,
    response_ptr: ?*ExecutableCmdlineResponse = null,

    pub fn response(self: *const ExecutableCmdlineRequest) ?*ExecutableCmdlineResponse {
        return readResponse(ExecutableCmdlineResponse, &self.response_ptr);
    }
};

// Firmware type

pub const FirmwareType = enum(u64) {
    x86bios = 0,
    efi32 = 1,
    efi64 = 2,
    sbi = 3,
    _,
};

pub const FirmwareTypeResponse = extern struct {
    revision: u64,
    firmware_type: FirmwareType,
};

pub const FirmwareTypeRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x8c2f75d90bef28a8, 0x7045a4688eac00c3 },
    revision: u64 = 0,
    response_ptr: ?*FirmwareTypeResponse = null,

    pub fn response(self: *const FirmwareTypeRequest) ?*FirmwareTypeResponse {
        return readResponse(FirmwareTypeResponse, &self.response_ptr);
    }
};

// Stack size

pub const StackSizeResponse = extern struct {
    revision: u64,
};

pub const StackSizeRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x224ef0460a8e8926, 0xe1cb0fc25f46ea3d },
    revision: u64 = 0,
    response_ptr: ?*StackSizeResponse = null,
    stack_size: u64,

    pub fn response(self: *const StackSizeRequest) ?*StackSizeResponse {
        return readResponse(StackSizeResponse, &self.response_ptr);
    }
};

// HHDM

pub const HhdmResponse = extern struct {
    revision: u64,
    offset: u64,
};

pub const HhdmRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x48dcf1cb8ad2b852, 0x63984e959a98244b },
    revision: u64 = 0,
    response_ptr: ?*HhdmResponse = null,

    pub fn response(self: *const HhdmRequest) ?*HhdmResponse {
        return readResponse(HhdmResponse, &self.response_ptr);
    }
};

// Framebuffer

pub const framebuffer_rgb: u8 = 1;

pub const FramebufferRotation = enum(u64) {
    rotate_0 = 0,
    rotate_90 = 1,
    rotate_180 = 2,
    rotate_270 = 3,
    _,
};

pub const VideoMode = extern struct {
    pitch: u64,
    width: u64,
    height: u64,
    bpp: u16,
    memory_model: u8,
    red_mask_size: u8,
    red_mask_shift: u8,
    green_mask_size: u8,
    green_mask_shift: u8,
    blue_mask_size: u8,
    blue_mask_shift: u8,
};

pub const Framebuffer = extern struct {
    address: [*]u8,
    width: u64,
    height: u64,
    pitch: u64,
    bpp: u16,
    memory_model: u8,
    red_mask_size: u8,
    red_mask_shift: u8,
    green_mask_size: u8,
    green_mask_shift: u8,
    blue_mask_size: u8,
    blue_mask_shift: u8,
    unused: [7]u8,
    edid_size: u64,
    edid: ?*anyopaque,
    // response revision 1
    mode_count: u64,
    modes: ?[*]*VideoMode,
    // response revision 2
    upright_rotation: FramebufferRotation,

    /// Requires response revision >= 1.
    pub fn getModes(self: *const Framebuffer) []*VideoMode {
        const m = self.modes orelse return &.{};
        return m[0..self.mode_count];
    }

    pub fn getEdid(self: *const Framebuffer) ?[]u8 {
        const e = self.edid orelse return null;
        const ptr: [*]u8 = @ptrCast(e);
        return ptr[0..self.edid_size];
    }
};

pub const FramebufferResponse = extern struct {
    revision: u64,
    framebuffer_count: u64,
    framebuffers: [*]*Framebuffer,

    pub fn getFramebuffers(self: *const FramebufferResponse) []*Framebuffer {
        return self.framebuffers[0..self.framebuffer_count];
    }
};

pub const FramebufferRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x9d5827dcd881dd75, 0xa3148604f6fab11b },
    revision: u64 = 0,
    response_ptr: ?*FramebufferResponse = null,

    pub fn response(self: *const FramebufferRequest) ?*FramebufferResponse {
        return readResponse(FramebufferResponse, &self.response_ptr);
    }
};

// Flanterm framebuffer init params

pub const FlantermFbRotation = enum(u64) {
    rotate_0 = 0,
    rotate_90 = 1,
    rotate_180 = 2,
    rotate_270 = 3,
    _,
};

pub const FlantermFbInitParams = extern struct {
    canvas: ?[*]u32,
    canvas_size: u64,
    ansi_colours: [8]u32,
    ansi_bright_colours: [8]u32,
    default_bg: u32,
    default_fg: u32,
    default_bg_bright: u32,
    default_fg_bright: u32,
    font: ?*anyopaque,
    font_width: u64,
    font_height: u64,
    font_spacing: u64,
    font_scale_x: u64,
    font_scale_y: u64,
    margin: u64,
    rotation: FlantermFbRotation,
};

pub const FlantermFbInitParamsResponse = extern struct {
    revision: u64,
    entry_count: u64,
    entries: [*]*FlantermFbInitParams,

    pub fn getEntries(self: *const FlantermFbInitParamsResponse) []*FlantermFbInitParams {
        return self.entries[0..self.entry_count];
    }
};

pub const FlantermFbInitParamsRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x3259399fe7c5f126, 0xe01c1c8c5db9d1a9 },
    revision: u64 = 0,
    response_ptr: ?*FlantermFbInitParamsResponse = null,

    pub fn response(self: *const FlantermFbInitParamsRequest) ?*FlantermFbInitParamsResponse {
        return readResponse(FlantermFbInitParamsResponse, &self.response_ptr);
    }
};

// Paging mode

pub const PagingMode = switch (builtin.cpu.arch) {
    .x86_64, .aarch64 => enum(u64) {
        four_level = 0,
        five_level = 1,
        _,

        pub const min: @This() = .four_level;
        pub const default: @This() = .four_level;
        pub const max: @This() = .five_level;
    },
    .riscv64 => enum(u64) {
        sv39 = 0,
        sv48 = 1,
        sv57 = 2,
        _,

        pub const min: @This() = .sv39;
        pub const default: @This() = .sv48;
        pub const max: @This() = .sv57;
    },
    .loongarch64 => enum(u64) {
        four_level = 0,
        _,

        pub const min: @This() = .four_level;
        pub const default: @This() = .four_level;
        pub const max: @This() = .four_level;
    },
    else => @compileError("limine: unsupported architecture"),
};

pub const PagingModeResponse = extern struct {
    revision: u64,
    mode: PagingMode,
};

pub const PagingModeRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x95c1a0edab0944cb, 0xa4e5cb3842f7488a },
    revision: u64 = 0,
    response_ptr: ?*PagingModeResponse = null,
    mode: PagingMode = PagingMode.default,
    max_mode: PagingMode = PagingMode.max,
    min_mode: PagingMode = PagingMode.min,

    pub fn response(self: *const PagingModeRequest) ?*PagingModeResponse {
        return readResponse(PagingModeResponse, &self.response_ptr);
    }
};

// Multiprocessor (MP)

pub const MpInfo = switch (builtin.cpu.arch) {
    .x86_64 => MpInfoX86_64,
    .aarch64 => MpInfoAarch64,
    .riscv64 => MpInfoRiscv64,
    .loongarch64 => MpInfoLoongarch64,
    else => @compileError("limine: unsupported architecture"),
};

pub const MpResponse = switch (builtin.cpu.arch) {
    .x86_64 => MpResponseX86_64,
    .aarch64 => MpResponseAarch64,
    .riscv64 => MpResponseRiscv64,
    .loongarch64 => MpResponseLoongarch64,
    else => @compileError("limine: unsupported architecture"),
};

pub const GotoAddress = *const fn (*MpInfo) callconv(.c) void;

/// Wake an AP by writing its goto address (volatile store; the bootloader's trampoline spins on this field).
pub fn gotoAddress(info: *MpInfo, entry: GotoAddress) void {
    @as(*volatile ?GotoAddress, @ptrCast(&info.goto_address)).* = entry;
}

pub const MpInfoX86_64 = extern struct {
    processor_id: u32,
    lapic_id: u32,
    reserved: u64,
    goto_address: ?*const fn (*MpInfoX86_64) callconv(.c) void,
    extra_argument: u64,
};

pub const MpInfoAarch64 = extern struct {
    processor_id: u32,
    reserved1: u32,
    mpidr: u64,
    reserved: u64,
    goto_address: ?*const fn (*MpInfoAarch64) callconv(.c) void,
    extra_argument: u64,
};

pub const MpInfoRiscv64 = extern struct {
    processor_id: u64,
    hartid: u64,
    reserved: u64,
    goto_address: ?*const fn (*MpInfoRiscv64) callconv(.c) void,
    extra_argument: u64,
};

pub const MpInfoLoongarch64 = extern struct {
    processor_id: u64,
    phys_id: u64,
    reserved: u64,
    goto_address: ?*const fn (*MpInfoLoongarch64) callconv(.c) void,
    extra_argument: u64,
};

pub const MpResponseX86_64 = extern struct {
    revision: u64,
    flags: MpResponseFlagsX86_64,
    bsp_lapic_id: u32,
    cpu_count: u64,
    cpus: [*]*MpInfoX86_64,

    pub fn getCpus(self: *const MpResponseX86_64) []*MpInfoX86_64 {
        return self.cpus[0..self.cpu_count];
    }
};

pub const MpResponseAarch64 = extern struct {
    revision: u64,
    flags: u64,
    bsp_mpidr: u64,
    cpu_count: u64,
    cpus: [*]*MpInfoAarch64,

    pub fn getCpus(self: *const MpResponseAarch64) []*MpInfoAarch64 {
        return self.cpus[0..self.cpu_count];
    }
};

pub const MpResponseRiscv64 = extern struct {
    revision: u64,
    flags: u64,
    bsp_hartid: u64,
    cpu_count: u64,
    cpus: [*]*MpInfoRiscv64,

    pub fn getCpus(self: *const MpResponseRiscv64) []*MpInfoRiscv64 {
        return self.cpus[0..self.cpu_count];
    }
};

pub const MpResponseLoongarch64 = extern struct {
    revision: u64,
    flags: u64,
    bsp_phys_id: u64,
    cpu_count: u64,
    cpus: [*]*MpInfoLoongarch64,

    pub fn getCpus(self: *const MpResponseLoongarch64) []*MpInfoLoongarch64 {
        return self.cpus[0..self.cpu_count];
    }
};

pub const MpResponseFlagsX86_64 = packed struct(u32) {
    x2apic: bool = false,
    _reserved: u31 = 0,
};

pub const MpRequestFlags = packed struct(u64) {
    /// x86_64 only: enable x2APIC.
    x2apic: bool = false,
    _reserved: u63 = 0,
};

pub const MpRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x95a67b819a1b857e, 0xa0b61b723b6a73e0 },
    revision: u64 = 0,
    response_ptr: ?*MpResponse = null,
    flags: MpRequestFlags = .{},

    pub fn response(self: *const MpRequest) ?*MpResponse {
        return readResponse(MpResponse, &self.response_ptr);
    }
};

// Memory map

pub const MemmapType = enum(u64) {
    usable = 0,
    reserved = 1,
    acpi_reclaimable = 2,
    acpi_nvs = 3,
    bad_memory = 4,
    bootloader_reclaimable = 5,
    executable_and_modules = 6,
    framebuffer = 7,
    reserved_mapped = 8,
    _,
};

pub const MemmapEntry = extern struct {
    base: u64,
    length: u64,
    type: MemmapType,
};

pub const MemmapResponse = extern struct {
    revision: u64,
    entry_count: u64,
    entries: [*]*MemmapEntry,

    pub fn getEntries(self: *const MemmapResponse) []*MemmapEntry {
        return self.entries[0..self.entry_count];
    }
};

pub const MemmapRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x67cf3d9d378a806f, 0xe304acdfc50c3c62 },
    revision: u64 = 0,
    response_ptr: ?*MemmapResponse = null,

    pub fn response(self: *const MemmapRequest) ?*MemmapResponse {
        return readResponse(MemmapResponse, &self.response_ptr);
    }
};

// Entry point

pub const EntryPoint = *const fn () callconv(.c) void;

pub const EntryPointResponse = extern struct {
    revision: u64,
};

pub const EntryPointRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x13d86c035a1cd3e1, 0x2b0caa89d8f3026a },
    revision: u64 = 0,
    response_ptr: ?*EntryPointResponse = null,
    entry: ?EntryPoint = null,

    pub fn response(self: *const EntryPointRequest) ?*EntryPointResponse {
        return readResponse(EntryPointResponse, &self.response_ptr);
    }
};

// Executable file

pub const ExecutableFileResponse = extern struct {
    revision: u64,
    executable_file: *File,
};

pub const ExecutableFileRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0xad97e90e83f1ed67, 0x31eb5d1c5ff23b69 },
    revision: u64 = 0,
    response_ptr: ?*ExecutableFileResponse = null,

    pub fn response(self: *const ExecutableFileRequest) ?*ExecutableFileResponse {
        return readResponse(ExecutableFileResponse, &self.response_ptr);
    }
};

// Modules

pub const InternalModuleFlags = packed struct(u64) {
    required: bool = false,
    compressed: bool = false,
    _reserved: u62 = 0,
};

pub const InternalModule = extern struct {
    path: [*:0]const u8,
    string: ?[*:0]const u8 = null,
    flags: InternalModuleFlags = .{},
};

pub const ModuleResponse = extern struct {
    revision: u64,
    module_count: u64,
    modules: [*]*File,

    pub fn getModules(self: *const ModuleResponse) []*File {
        return self.modules[0..self.module_count];
    }
};

pub const ModuleRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x3e7e279702be32af, 0xca1c4f3bd1280cee },
    /// set to 1 if you use 'internal_modules'.
    revision: u64 = 0,
    response_ptr: ?*ModuleResponse = null,
    // request revision 1
    internal_module_count: u64 = 0,
    internal_modules: ?[*]const *const InternalModule = null,

    pub fn response(self: *const ModuleRequest) ?*ModuleResponse {
        return readResponse(ModuleResponse, &self.response_ptr);
    }
};

// RSDP

pub const RsdpResponse = extern struct {
    revision: u64,
    address: *anyopaque,
};

pub const RsdpRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0xc5e77b6b397e7b43, 0x27637845accdcf3c },
    revision: u64 = 0,
    response_ptr: ?*RsdpResponse = null,

    pub fn response(self: *const RsdpRequest) ?*RsdpResponse {
        return readResponse(RsdpResponse, &self.response_ptr);
    }
};

// SMBIOS

pub const SmbiosResponse = extern struct {
    revision: u64,
    entry_32: ?*anyopaque,
    entry_64: ?*anyopaque,
};

pub const SmbiosRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x9e9046f11e095391, 0xaa4a520fefbde5ee },
    revision: u64 = 0,
    response_ptr: ?*SmbiosResponse = null,

    pub fn response(self: *const SmbiosRequest) ?*SmbiosResponse {
        return readResponse(SmbiosResponse, &self.response_ptr);
    }
};

// Efi system table

pub const EfiSystemTableResponse = extern struct {
    revision: u64,
    address: *anyopaque,
};

pub const EfiSystemTableRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x5ceba5163eaaf6d6, 0x0a6981610cf65fcc },
    revision: u64 = 0,
    response_ptr: ?*EfiSystemTableResponse = null,

    pub fn response(self: *const EfiSystemTableRequest) ?*EfiSystemTableResponse {
        return readResponse(EfiSystemTableResponse, &self.response_ptr);
    }
};

// TPM event log

pub const TpmEventLogFormat = enum(u64) {
    tcg_1_2 = 1,
    tcg_2 = 2,
    _,
};

pub const TpmEventLogResponse = extern struct {
    revision: u64,
    format: TpmEventLogFormat,
    size: u64,
    address: *anyopaque,

    pub fn data(self: *const TpmEventLogResponse) []u8 {
        const ptr: [*]u8 = @ptrCast(self.address);
        return ptr[0..self.size];
    }
};

pub const TpmEventLogRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x98e094fc7e76e979, 0xee8d8775c54e1d1f },
    revision: u64 = 0,
    response_ptr: ?*TpmEventLogResponse = null,

    pub fn response(self: *const TpmEventLogRequest) ?*TpmEventLogResponse {
        return readResponse(TpmEventLogResponse, &self.response_ptr);
    }
};

// EFI memory map

pub const EfiMemmapResponse = extern struct {
    revision: u64,
    memmap: *anyopaque,
    memmap_size: u64,
    desc_size: u64,
    desc_version: u64,
};

pub const EfiMemmapRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x7df62a431d6872d5, 0xa4fcdfb3e57306c8 },
    revision: u64 = 0,
    response_ptr: ?*EfiMemmapResponse = null,

    pub fn response(self: *const EfiMemmapRequest) ?*EfiMemmapResponse {
        return readResponse(EfiMemmapResponse, &self.response_ptr);
    }
};

// Date at boot

pub const DateAtBootResponse = extern struct {
    revision: u64,
    timestamp: i64,
};

pub const DateAtBootRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x502746e184c088aa, 0xfbc5ec83e6327893 },
    revision: u64 = 0,
    response_ptr: ?*DateAtBootResponse = null,

    pub fn response(self: *const DateAtBootRequest) ?*DateAtBootResponse {
        return readResponse(DateAtBootResponse, &self.response_ptr);
    }
};

// Executable address

pub const ExecutableAddressResponse = extern struct {
    revision: u64,
    physical_base: u64,
    virtual_base: u64,
};

pub const ExecutableAddressRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x71ba76863cc55f63, 0xb2644a48c516a487 },
    revision: u64 = 0,
    response_ptr: ?*ExecutableAddressResponse = null,

    pub fn response(self: *const ExecutableAddressRequest) ?*ExecutableAddressResponse {
        return readResponse(ExecutableAddressResponse, &self.response_ptr);
    }
};

// Device tree blob

pub const DtbResponse = extern struct {
    revision: u64,
    dtb_ptr: *anyopaque,
};

pub const DtbRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0xb40ddb48fb54bac7, 0x545081493f81ffb7 },
    revision: u64 = 0,
    response_ptr: ?*DtbResponse = null,

    pub fn response(self: *const DtbRequest) ?*DtbResponse {
        return readResponse(DtbResponse, &self.response_ptr);
    }
};

// RISC-V VSP hart ID

pub const RiscvBspHartidResponse = extern struct {
    revision: u64,
    bsp_hartid: u64,
};

pub const RiscvBspHartidRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x1369359f025525f9, 0x2ff2a56178391bb6 },
    revision: u64 = 0,
    response_ptr: ?*RiscvBspHartidResponse = null,

    pub fn response(self: *const RiscvBspHartidRequest) ?*RiscvBspHartidResponse {
        return readResponse(RiscvBspHartidResponse, &self.response_ptr);
    }
};

// Bootloader performance

pub const BootloaderPerformanceResponse = extern struct {
    revision: u64,
    reset_usec: u64,
    init_usec: u64,
    exec_usec: u64,
};

pub const BootloaderPerformanceRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x6b50ad9bf36d13ad, 0xdc4c7e88fc759e17 },
    revision: u64 = 0,
    response_ptr: ?*BootloaderPerformanceResponse = null,

    pub fn response(self: *const BootloaderPerformanceRequest) ?*BootloaderPerformanceResponse {
        return readResponse(BootloaderPerformanceResponse, &self.response_ptr);
    }
};

// x86_64: keep IOMMU

pub const X86_64KeepIommuResponse = extern struct {
    revision: u64,
};

pub const X86_64KeepIommuRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x8ebaabe51f490179, 0x2aa86a59ffb4ab0f },
    revision: u64 = 0,
    response_ptr: ?*X86_64KeepIommuResponse = null,

    pub fn response(self: *const X86_64KeepIommuRequest) ?*X86_64KeepIommuResponse {
        return readResponse(X86_64KeepIommuResponse, &self.response_ptr);
    }
};

// TSC frequency

pub const TscFrequencyResponse = extern struct {
    revision: u64,
    frequency: u64,
};

pub const TscFrequencyRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x10f2ee1d87d195e4, 0xf747a2b78f6ddb31 },
    revision: u64 = 0,
    response_ptr: ?*TscFrequencyResponse = null,

    pub fn response(self: *const TscFrequencyRequest) ?*TscFrequencyResponse {
        return readResponse(TscFrequencyResponse, &self.response_ptr);
    }
};

// Entropy

pub const EntropyResponse = extern struct {
    revision: u64,
    value_count: u64,
    values: [*]u64,

    pub fn getValues(self: *const EntropyResponse) []u64 {
        return self.values[0..self.value_count];
    }
};

pub const EntropyRequest = extern struct {
    id: [4]u64 = common_magic ++ .{ 0x65ea80255d5682c5, 0x9117240723f493eb },
    revision: u64 = 0,
    response_ptr: ?*EntropyResponse = null,
    value_count: u64,

    pub fn response(self: *const EntropyRequest) ?*EntropyResponse {
        return readResponse(EntropyResponse, &self.response_ptr);
    }
};
