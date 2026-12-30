export ParseFailure, Parser, parse, recognize1


"""
A `ParseFailure` is noted in the `parse_failures` field of a
[`Parser`](@ref) for each prospective syntax mismatch.  Its fields are:

* `failing_index`: the index into input where the mismatch occurred.
* `failing_node`: The node that the input did not match.
* `failing_reason`: a String explaining the failure.
"""
struct ParseFailure
    failing_index::Int    # the position in input that failed to match failing_node
    failing_node::BNFNode
    failing_reason::AbstractString
end

function Base.string(pf::ParseFailure)
    join(["Parse failure",
          "@$(pf.failing_index)",
          pf.failing_node,     # path_to_node(pf.failing_node),
          pf.failing_reason],
         " ")
end


# A node may be tried again at the same index with a tighter EndFenced bound.
const ParseKey = Tuple{String, AbstractString, Int, Int}

"""
    Parser()

`Parser` encapulates various bookkeeping and debugging functionality
during parsing.

The `parse_failures` field accumulates [`ParseFailure`](@ref) objects
during the parse.  These describe each node mismatch failure.
"""
mutable struct Parser
    # debug_bnfnodes is a list of the node uid's of nodes that should
    # be `@info` logged when they match the current input at the
    # specified index.
    debug_bnfnodes::Vector{<:AbstractString}
    call_counter::Int
    recognize1_cache::Dict{ParseKey, Tuple}
    pending_parses::Set{ParseKey}
    # Try to give the user a hint of where the parse is failing:
    parse_failures::Set{ParseFailure}

    Parser(debug_bnfnodes::Vector{<:AbstractString}=String[];
           pending_parses=Set{ParseKey}()) =
        new(debug_bnfnodes, 1, Dict{ParseKey, Tuple}(), pending_parses, Set{ParseFailure}())
end

function parse_failed_at(parser::Parser, failing_index::Int, failing_node::BNFNode,
                         reason::AbstractString)
    parse_failed_at(parser, ParseFailure(failing_index, failing_node, reason))
end

function parse_failed_at(parser::Parser, pf::ParseFailure)
    best_so_far = maximum(pf -> pf.failing_index,
                          parser.parse_failures;
                          init = 1)
    if pf.failing_index < best_so_far
        # Ignore.  We've already done better.
        return
    end
    if pf.failing_index == best_so_far
        push!(parser.parse_failures, pf)
    else
        empty!(parser.parse_failures)
        push!(parser.parse_failures, pf)
    end
    nothing
end


"""
    parse(n::BNFNode, input::AbstractString; index = firstindex(input), finish = lastindex(input), parser::Parser = Parser(), context = nothing, report_file::AbstractString="")

`parse` is the preferred entry point for invoking the parser.  This is
where all of the argument defaulting happens.

Do not confuse `parse` with `Base.parse`.

`parse` returns four values: a boolean indicating if the parse was
successful; the value that was read; the next index into the input;
and the `Parser` object.

The `parse_failures` field of that `Parser` has a `Set` of
[`ParseFailure`](@ref) objects which expose unsuccessful paths through
the node tree.

DEBUGGING:

If report_file is provided it should name an HTML file to be written.
It will present the log of node invocations and results.  You can use
the `parser` keyarg to provide a [`Parser`](@ref) that has been told
which nodes should be logged.  You can use
[`note_nodes_to_debug`](@ref) to tell that parser which nodes to log
based on a predicate function.  It's probably best to just log all
nodes.  The function [`should_enable_debug_logging_for`](@ref) is
provided to not include some of the noisier nodes from logging.
"""
function parse(node::BNFNode, input::AbstractString;
               index = firstindex(input), finish = lastindex(input), 
               parser::Parser = Parser(), context = nothing,
               report_file::AbstractString="")
    if report_file == ""
        matched, v, i = recognize1(parser, node, input, index, finish, context)
        return matched, v, i, parser
    else
        let
            logger = TestLogger()
            with_logger(logger) do
                matched, v, i = recognize1(parser, node, input, index, finish, context)
            end
            process_and_report_parser_debug_log(parser, node, input, logger, report_file)
            return matched, v, i, parser
        end
    end
end


"""
    recognize1(n::BNFNode, input::AbstractString; parser = Parser(), index = 1, finish = lastindex(input), context = nothing)
    recognize1(p::Parser, n::BNFNode, input::AbstractString; index = 1, finish = lastindex(input), context = nothing)

`recognize1` is a common intermediate point used by `recognize` in the
parsing process to perform logging.

Re-entering a node on the same input range before it returns raises an
error. A completed empty match can be reused at the same position.

Returns three values: whether the node matched the input, the parsed
value represented by the matched input, and the next index into
`input`.
"""
recognize1(n::BNFNode, input::AbstractString;
           parser = Parser(), index = firstindex(input), finish = lastindex(input),
           context = nothing) =
               recognize1(parser, n, input, index, finish, context)

function recognize1(p::Parser, n::BNFNode, input::AbstractString,
                    index::Int, finish::Int, context)
    dbg = n.uid in p.debug_bnfnodes
    p.call_counter += 1
    call_counter = p.call_counter
    key = (n.uid, input, index, finish)
    if dbg
        node = pretty(n)
        @info "recognize1" call_counter node index "trying"
        cached = haskey(p.recognize1_cache, key)
    end
    result = get!(p.recognize1_cache, key) do
        # in! inserts a new key and returns false, or returns true on re-entry.
        if in!(key, p.pending_parses)
            @info "recognize1" call_counter node = pretty(n) index infinite_recursion=true
            error("infinite recursion during parse of $(n.uid) at index $index")
        end
        try
            recognize(p, n, input, index, finish, context)
        finally
            delete!(p.pending_parses, key)
        end
    end
    if dbg
        if cached
            @info "recognize1" call_counter node index = result[3] cacheed_result = result
        else
            matched, v, i = result
            @info "recognize1" call_counter node index "returning" matched v i
        end
    end
    return result
end

