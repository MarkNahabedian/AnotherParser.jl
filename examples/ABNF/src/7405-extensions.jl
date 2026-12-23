# Extensions defined in RFC7405.

#=
         char-val       =  case-insensitive-string /
                           case-sensitive-string
=#
DerivationRule(:ABNF, "char-val",
               Alternatives(BNFRef(:ABNF, "case-insensitive-string"),
                            BNFRef(:ABNF, "case-sensitive-string")))

#=
         case-insensitive-string =
                           [ "%i" ] quoted-string
=#
DerivationRule(:ABNF, "case-insensitive-string",
               Sequence(Repeat(StringLiteral("%i"); min=0, max=1),
                        BNFRef(:ABNF, "quoted-string"))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   StringLiteral(value[2], false)
               end

#=
         case-sensitive-string =
                           "%s" quoted-string
=#
DerivationRule(:ABNF, "case-sensitive-string",
               Sequence(StringLiteral("%s"),
                        BNFRef(:ABNF, "quoted-string"))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   StringLiteral(value[2], true)
               end

#=
         quoted-string  =  DQUOTE *(%x20-21 / %x23-7E) DQUOTE
                                ; quoted string of SP and VCHAR
                                ;  without DQUOTE
=#
DerivationRule(:ABNF, "quoted-string",
               Sequence(BNFRef(:ABNF, "DQUOTE"),
                        Repeat(
                            Alternatives([ CharacterLiteral(Char(x)) for x in 0x20:0x21 ]...,
                                         [ CharacterLiteral(Char(x)) for x in 0x23:0x7e ]...)),
                        BNFRef(:ABNF, "DQUOTE"))
               ).constructor = function (context::Symbol, input::AbstractString, from::Int, to::Int, value)
                   input[from+1 : to-1]
               end

