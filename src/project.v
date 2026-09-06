/*
 * Copyright (c) 2026 Vic Al
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_mariavictoriaalm_qubit_sim (
    input  wire [7:0] ui_in,    // Entradas dedicadas
    output wire [7:0] uo_out,   // Salidas dedicadas
    input  wire [7:0] uio_in,   // IOs bidireccionales: entrada
    output wire [7:0] uio_out,  // IOs bidireccionales: salida
    output wire [7:0] uio_oe,   // IOs bidireccionales: habilitación (1=salida)
    input  wire       ena,      // Siempre a 1 cuando el diseño está activo
    input  wire       clk,      // Clock
    input  wire       rst_n     // Reset (activo en bajo)
);

    // Entradas directas
    wire in_q1    = ui_in[0]; // SW1: Estado inicial Q1
    wire in_q2    = ui_in[1]; // SW2: Estado inicial Q2
    wire apply_h  = ui_in[2]; // SW3: Operacion Hadamard
    wire measure  = ui_in[3]; // SW4: Medicion / Colapso

    assign uio_oe  = 8'b0;
    assign uio_out = 8'b0;

    // Umbral de probabilidad sobre 256: P(colapsa a 0) = thresh/256.
    // 0   -> colapsa siempre a 1 (estado definido |1>)
    // 255 -> colapsa (casi) siempre a 0 (estado definido |0>)
    // 128 -> 50/50 (superposicion tras Hadamard)
    localparam [7:0] THRESH_0 = 8'd0;
    localparam [7:0] THRESH_1 = 8'd255;
    localparam [7:0] THRESH_H = 8'd128;

    // Un unico flag de "arranque": tras el reset asincrono (a un valor
    // CONSTANTE, como esperan las celdas fisicas de Sky130), el primer
    // flanco de reloj carga el estado inicial desde ui_in de forma
    // SINCRONA. Esto evita reset asincronos con valor no constante
    // (que Sky130 no soporta de forma nativa y que Yosys tenia que
    // reconstruir con logica extra).
    reg init_done;

    // --- BLOQUE 1: Qubit 1 Independiente ---
    reg [7:0] q1_thresh;
    reg q1_measured;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            q1_thresh   <= THRESH_0;
            q1_measured <= 1'b0;
        end else if (!init_done) begin
            q1_thresh   <= (!in_q1) ? THRESH_1 : THRESH_0;
            q1_measured <= in_q1;
        end else if (apply_h) begin
            q1_thresh   <= THRESH_H;
        end else if (measure) begin
            q1_measured <= (lfsr1 < q1_thresh) ? 1'b0 : 1'b1;
        end
    end

    // --- BLOQUE 2: Qubit 2 Independiente ---
    reg [7:0] q2_thresh;
    reg q2_measured;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            q2_thresh   <= THRESH_0;
            q2_measured <= 1'b0;
        end else if (!init_done) begin
            q2_thresh   <= (!in_q2) ? THRESH_1 : THRESH_0;
            q2_measured <= in_q2;
        end else if (apply_h) begin
            q2_thresh   <= THRESH_H;
        end else if (measure) begin
            q2_measured <= (lfsr2 < q2_thresh) ? 1'b0 : 1'b1;
        end
    end

    // --- BLOQUE 3: Qubits Entrelazados (00 o 11 correlacionados) ---
    reg [7:0] c00_thresh;
    reg [1:0] ent_measured;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            c00_thresh   <= THRESH_0;
            ent_measured <= 2'b00;
        end else if (!init_done) begin
            c00_thresh   <= (!in_q1 && !in_q2) ? THRESH_1 : THRESH_0;
            ent_measured <= {in_q2, in_q1};
        end else if (apply_h) begin
            c00_thresh   <= THRESH_H;
        end else if (measure) begin
            ent_measured <= (lfsr3 < c00_thresh) ? 2'b00 : 2'b11;
        end
    end

    // --- Flag de arranque (reset asincrono a valor CONSTANTE) ---
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            init_done <= 1'b0;
        end else if (!init_done) begin
            init_done <= 1'b1;
        end
    end

    // --- Generadores LFSR (maximal-length, taps 8,6,5,4 -> periodo 255) ---
    reg [7:0] lfsr1, lfsr2, lfsr3;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lfsr1 <= 8'h3B;
            lfsr2 <= 8'hC9;
            lfsr3 <= 8'h6F;
        end else begin
            lfsr1 <= {lfsr1[6:0], lfsr1[7] ^ lfsr1[5] ^ lfsr1[4] ^ lfsr1[3]};
            lfsr2 <= {lfsr2[6:0], lfsr2[7] ^ lfsr2[5] ^ lfsr2[4] ^ lfsr2[3]};
            lfsr3 <= {lfsr3[6:0], lfsr3[7] ^ lfsr3[5] ^ lfsr3[4] ^ lfsr3[3]};
        end
    end

    // Salidas a los LEDs
    assign uo_out[0]   = q1_measured;     // LED 1: Qubit 1 Solo
    assign uo_out[1]   = q2_measured;     // LED 2: Qubit 2 Solo
    assign uo_out[2]   = ent_measured[0]; // LED 3: Entrelazado Q1
    assign uo_out[3]   = ent_measured[1]; // LED 4: Entrelazado Q2
    assign uo_out[7:4] = 4'b0000;

    // Lista las entradas no usadas para evitar warnings de lint
    wire _unused = &{ena, uio_in, 1'b0};

endmodule
