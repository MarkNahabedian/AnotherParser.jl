# Run a parsing operation and generate a more readable and concise
# HTML format of the resulting log.

using XML
using XML: Document, Element, Text, Comment, CData, escape
using Logging
using Test: TestLogger

export note_nodes_to_debug, should_enable_debug_logging_for


PARSER_DEBUG_CSS = read(joinpath(@__DIR__, "debug_parser_formatting.css"), String)

PARSER_DEBUG_SCRIPT = read(joinpath(@__DIR__, "debug_parser_javascript.js"), String)


"""
    note_nodes_to_debug(parser::Parser, grammar::BNFGrammar, enable_debug_logging_for)

Updates the `debug_bnfnodes` field of `parser` to enable debug logging
for those nodes of `grammar` that satisfy `enable_debug_logging_for`,
a function which takes a `BNFNode` as argument and returns a `Bool`
whuch is true is logging should be performed for that node.
"""
function note_nodes_to_debug(parser::Parser, grammar::BNFGrammar,
                            enable_debug_logging_for)
    for rule in values(grammar.derivations)
        walk_nodes(rule) do node
            if enable_debug_logging_for(node)
                push!(parser.debug_bnfnodes, node.uid)
            end
        end
    end
    parser
end


"""
    should_enable_debug_logging_for(node::BNFNode)

Can be passed to [`note_nodes_to_debug`](@ref) to avoid logging of
[`CharacterLiteral`](@ref) nodes and of [`Alternatives`](@ref) nodes
where every alternative is a `CharacterLiteral node.
"""
function should_enable_debug_logging_for(node::BNFNode)
    # Don't enable logging for tedious nodes:
    if node isa Alternatives && all(n -> n isa CharacterLiteral, node.alternatives)
        false
    elseif node isa CharacterLiteral
        false
    else
        true
    end
end


is_parse_start(log_entry) =
    haskey(log_entry.kwargs, :trying)

is_cache_hit(log_entry) =
    haskey(log_entry.kwargs, :cacheed_result)

is_recursion(log_entry) =
    get(log_entry.kwargs, :infinite_recursion, false)

is_match(log_entry) =
    haskey(log_entry.kwargs, :matched)

is_parse_end(log_entry) =
    is_cache_hit(log_entry) ||
    is_match(log_entry) ||
    is_recursion(log_entry)


function match_log_records(logger::TestLogger)
    # Match log records by call_counter:
    call_counter_index = Dict()
    for i in 1 : length(logger.logs)
        lr = logger.logs[i]
        if !haskey(lr.kwargs, :call_counter)
            continue
        end
        cc = lr.kwargs[:call_counter]
        if !haskey(call_counter_index, cc)
            call_counter_index[cc] = []
        end
        push!(call_counter_index[cc], i)
    end
    # Match the end record to the start record:
    start_to_end = Dict()
    for cc_match in values(call_counter_index)
        start = nothing
        fin = nothing
        for i in cc_match
            if is_parse_start(logger.logs[i])
                start = i
            end
            if is_parse_end(logger.logs[i])
                fin = i
            end
        end
        if start != nothing && fin != nothing
            start_to_end[start] = fin
        end
    end
    start_to_end
end


function process_and_report_parser_debug_log(parser::Parser, node::BNFNode, input, logger, report_file)
    report_file = abspath(report_file)
    # Match logging records by call_counter and infer hierarchy:
    log_index_stack = []
    start_end_index = match_log_records(logger)
    log_entry_children = Dict{Int64, Vector{Int64}}()  # log entry index => [ log entry index ]
    for index in 1 : length(logger.logs)
        log_entry = logger.logs[index]
        if is_parse_start(log_entry)
            @assert !haskey(log_entry_children, index)
            log_entry_children[index] = []
            if !isempty(log_index_stack)
                push!(log_entry_children[last(log_index_stack)], index)
            end
            push!(log_index_stack, index)
        elseif is_parse_end(log_entry)
            @assert logger.logs[last(log_index_stack)].kwargs[:call_counter] ==
                log_entry.kwargs[:call_counter]
            push!(log_entry_children[last(log_index_stack)], index)
            pop!(log_index_stack)
        end
    end
    # global LOG_ENTRY_CHILDREN = log_entry_children
    # Write the HTML file:
    function conclusion_html(log_entry)
        if is_parse_start(log_entry)
            [ ]
        elseif is_cache_hit(log_entry)
            [ Element("div",
                      Text(escape("cahched result: $(log_entry.kwargs[:cacheed_result])"));
                      class="result")
              ]
        elseif is_recursion(log_entry)
            [ Element("div",
                      Text(escape("RECURSION!")))
              ]
        elseif is_match(log_entry)
            if log_entry.kwargs[:matched]
                [ Element("div",
                          Text(escape("result: $(log_entry.kwargs[:v])"));
                          class="result")
                  ]
            else
                [ Element("div",
                          Text("NO MATCH");
                          class="result")
                  ]
            end
        else
            error("unhandled log entry $log_entry")
        end
    end
    function log_tree(log_index)
        log_entry = logger.logs[log_index]
        Element("div",
                Element("span",
                        Text(escape(*("[$log_index]")));
                        title="log entry index",
                        class="log-index"),
                Element("span",
                        Text(escape("@$(log_entry.kwargs[:index])"));
                        # title="index into input",
                        # Show the remaining text instead:
                        title = escape("\"$(SubString(input, log_entry.kwargs[:index], length(input)))\""),
                        class="input-index"),
                Element("span",
                        Text(escape("$(log_entry.kwargs[:node])"));
                        title= "node description",
                        class="node-pretty"),
                if is_parse_start(log_entry)
                    if haskey(start_end_index, log_index)
                        let
                            end_record = logger.logs[start_end_index[log_index]]
                            [start_end_index[log_index]]
                            [
                                Element("div",
                                        conclusion_html(end_record)...;
                                        class="node-result")
                            ]
                        end
                    else
                        []
                    end
                else
                    conclusion_html(log_entry)
                end...,
                map(get(log_entry_children, log_index, [])) do child_index
                    if child_index == log_index
                        Comment("starting log entry")
                    else
                        log_tree(child_index)
                    end
                end...;
                id = "index-$log_index",
                class="level")
    end
    function parse_failure_html(pf::ParseFailure)
        Element("tr",
                Element("td",
                        Element("span",
                                Text(escape("@$(pf.failing_index)"));
                                # Show the remaining text:
                                title = escape("\"$(SubString(input, pf.failing_index, length(input)))\""),
                                class="input-index")),
                Element("td",
                        Element("span",
                                escape("$(pf.failing_node)");
                                class=class="node-pretty")),
                Element("td",
                        Element("span",
                                escape(pf.failing_reason);)))
    end
    # global LOG_ENTRIES = logger.logs
    doc = Document(
        Element("head",
                Element("head",
                        Element("style",
                                PARSER_DEBUG_CSS),
                        Element("script",
                                PARSER_DEBUG_SCRIPT)),
                Element("body",
                        Element("h1",
                                Text(pretty(node))),
                        Text("Parsing:"),
                        Element("div", Text(escape(input));
                                class="input-text"),
                        Element("div",
                                log_tree(minimum(keys(log_entry_children)));
                                class="log-tree"),
                        Text("Failures"),
                        Element("div",
                                Element("table",
                                        Element("tr",
                                                Element("th", "Index"),
                                                Element("th", "Failing Node"),
                                                Element("th", "Reason")),
                                        [ parse_failure_html(pf)
                                          for pf in parser.parse_failures ]...);
                                class="parse-failures"))))
    open(report_file, "w") do io
        XML.write(io, doc)
    end
    println("Wrote $report_file")
end

