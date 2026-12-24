"
I am signalled when bytes ask for more than a limit allows, such as values nested too deep or an update of a few bytes that stands for millions of items. See `YUpdate class>>maximumStructs` and `YValue class>>maximumDepth`.
"
Class {
	#name : 'YLimitError',
	#superclass : 'YDecodeError',
	#category : 'Yjs-Core-Errors',
	#package : 'Yjs-Core',
	#tag : 'Errors'
}
