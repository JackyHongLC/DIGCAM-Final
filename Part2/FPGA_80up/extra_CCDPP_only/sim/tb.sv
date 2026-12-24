`timescale 1ns/1ps
module tb;
    reg aclk=0, aresetn=0;
    always #5 aclk = ~aclk;
    reg [11:0] s_axi_awaddr=0, s_axi_araddr=0;
    reg [2:0] s_axi_awprot=0, s_axi_arprot=0;
    reg s_axi_awvalid=0, s_axi_wvalid=0, s_axi_bready=0;
    reg s_axi_arvalid=0, s_axi_rready=0;
    reg [31:0] s_axi_wdata=0;
    reg [3:0] s_axi_wstrb=15;
    wire s_axi_awready, s_axi_wready, s_axi_arready, s_axi_bvalid, s_axi_rvalid;
    wire [31:0] s_axi_rdata;
    wire [1:0] s_axi_rresp, s_axi_bresp;
    ccdpp uut(.*);
    integer sequence_id=0;
    task automatic wr(input [11:0] offset, input [31:0] value);
        begin
            // Rotate simultaneous, address-first, and data-first writes.
            fork
                begin
                    if (sequence_id%3==2) repeat(2) @(negedge aclk);
                    s_axi_awaddr=offset; s_axi_awvalid=1;
                    @(posedge aclk); while(!s_axi_awready) @(posedge aclk);
                    @(negedge aclk); s_axi_awvalid=0;
                end
                begin
                    if (sequence_id%3==1) repeat(2) @(negedge aclk);
                    s_axi_wdata=value; s_axi_wvalid=1;
                    @(posedge aclk); while(!s_axi_wready) @(posedge aclk);
                    @(negedge aclk); s_axi_wvalid=0;
                end
            join
            while(!s_axi_bvalid) @(negedge aclk);
            if(s_axi_bresp!==0) $fatal(1,"write error at %x",offset);
            s_axi_bready=1; @(negedge aclk); s_axi_bready=0;
            sequence_id=sequence_id+1;
        end
    endtask
    task automatic rd(input [11:0] offset, output [31:0] value);
        begin
            s_axi_araddr=offset; s_axi_arvalid=1;
            @(posedge aclk); while(!s_axi_arready) @(posedge aclk);
            @(negedge aclk); s_axi_arvalid=0;
            while(!s_axi_rvalid) @(negedge aclk);
            value=s_axi_rdata;
            @(negedge aclk);
            if(s_axi_rresp!==0 || !s_axi_rvalid || value!==s_axi_rdata)
                $fatal(1,"read error at %x",offset);
            s_axi_rready=1; @(negedge aclk); s_axi_rready=0;
        end
    endtask
    integer f, out_file, i, j, r, k, ref_bias, expect_byte, got, nneg=0, nwrap=0;
    integer row [0:129];
    reg [31:0] word, value;
    initial begin #5000000; $fatal(1,"simulation timeout"); end
    initial begin
        f=$fopen("image.txt","r"); out_file=$fopen("rtl_pixels.txt","w");
        if(!f || !out_file) $fatal(1,"file open failed");
        repeat(6) @(negedge aclk); aresetn=1;
        rd(0,value); if(value!==32'h43434432) $fatal(1,"ID");
        rd(8,value); if(value!==0) $fatal(1,"reset");
        for (r=0;r<70;r=r+1) begin
            if (r<64) begin
                for(i=0;i<130;i=i+1) begin
                    if($fscanf(f,"%d",row[i])!=1) $fatal(1,"short input");
                end
            end else begin
                for(i=0;i<128;i=i+1) row[i]=(i%2)?127:-128;
                case (r)
                    64: begin row[128]=-128; row[129]=-128; end
                    65: begin row[128]=127; row[129]=127; end
                    66: begin row[128]=-1; row[129]=0; end
                    67: begin row[128]=-128; row[129]=1; end
                    68: begin row[128]=127; row[129]=126; end
                    69: begin row[128]=0; row[129]=0; end
                endcase
            end
            ref_bias=(row[128]+row[129])/2;
            if(r<64 && (row[128]+row[129])<0 && (row[128]+row[129])%2!=0) nneg=nneg+1;
            for(j=0;j<32;j=j+1) begin
                for(k=0;k<4;k=k+1) word[k*8+:8]=row[4*j+k];
                wr(256+4*j,word);
            end
            wr(4,{16'b0,row[129][7:0],row[128][7:0]});
            rd(12,value); if(value[0]!==1) $fatal(1,"busy");
            rd(8,value); while(value===r) rd(8,value);
            if(value!==r+1) $fatal(1,"row count");
            rd(12,value); if(value[8:0]!=={ref_bias[7:0],1'b0}) $fatal(1,"bias");
            for(j=0;j<32;j=j+1) begin
                rd(256+4*j,value);
                for(k=0;k<4;k=k+1) begin
                    expect_byte=row[4*j+k]-ref_bias;
                    if(r<64 && (expect_byte < -128 || expect_byte>127)) nwrap=nwrap+1;
                    got=$signed(value[8*k+:8]);
                    if(got!==$signed(expect_byte[7:0])) $fatal(1,"pixel %d %d",r,4*j+k);
                    if(r<64) $fdisplay(out_file,"%0d",got);
                end
            end
        end
        $fclose(out_file); $fclose(f);
        $display("RTL PASS: image 64 rows / 8192 pixels, 6 extra rows / 768 edge cases");
        $display("Image: negative odd reference sums = %0d, wrapped bytes = %0d",nneg,nwrap);
        $finish;
    end
endmodule
