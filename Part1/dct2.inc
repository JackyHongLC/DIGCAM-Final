static bool trans_dct2(DisasContext *ctx, arg_dct2 *a)
{
    TCGv x = get_gpr(ctx, a->rs1, EXT_NONE);
    TCGv y = get_gpr(ctx, a->rs2, EXT_NONE);
    TCGv lo = tcg_temp_new(), hi = tcg_temp_new(), t = tcg_temp_new();
    TCGv dst = dest_gpr(ctx, a->rd);
    tcg_gen_sextract_tl(lo, x, 0, 16);
    tcg_gen_sextract_tl(t, y, 0, 16);
    tcg_gen_mul_tl(lo, lo, t);
    tcg_gen_sextract_tl(hi, x, 16, 16);
    tcg_gen_sextract_tl(t, y, 16, 16);
    tcg_gen_mul_tl(hi, hi, t);
    tcg_gen_add_tl(dst, lo, hi);
    tcg_gen_ext32s_tl(dst, dst);
    gen_set_gpr(ctx, a->rd, dst);
    return true;
}
