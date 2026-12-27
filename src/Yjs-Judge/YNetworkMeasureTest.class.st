"
I check that what `YNetworkMeasure` says about memory does not depend on what the image did before. The connections stay inside of the computer, and I need no Node.
"
Class {
	#name : 'YNetworkMeasureTest',
	#superclass : 'TestCase',
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'accessing' }
YNetworkMeasureTest >> defaultTimeLimit [

	^ 2 minutes
]

{ #category : 'tests' }
YNetworkMeasureTest >> testMemoryAfterALargeDocument [
	"The connection that brought the document has just ended, and its objects are not gone yet. They may not count as memory that the next connections give back. The document needs several megabytes, and the connections need less than one."

	| measure document before after |
	measure := YNetworkMeasure new.
	document := YDocument new.
	(document getText: 'text') add: (measure wordsOfSize: 4000000).
	before := measure memoryOfConnections: 20 saying: '' times: 1.
	measure millisecondsToOpen: document times: 1.
	after := measure memoryOfConnections: 20 saying: ''.
	self assert: before > 0.
	self assert: after > 0.
	self assert: (after - before) abs < 1000000
]
