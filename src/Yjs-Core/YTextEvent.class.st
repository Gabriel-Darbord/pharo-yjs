"
I tell what changed in a YText. My `delta` tells of the text and of its formatting, and counts in characters.

Reference: `YText.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YTextEvent',
	#superclass : 'YEvent',
	#instVars : [
		'unitDelta'
	],
	#category : 'Yjs-Core-Events',
	#package : 'Yjs-Core',
	#tag : 'Events'
}

{ #category : 'accessing' }
YTextEvent >> delta [
	"Answer a YDelta that tells what happened to the text and its formatting. It counts characters."

	delta ifNil: [ self readDeltas ].
	^ delta
]

{ #category : 'private' }
YTextEvent >> readDeltas [

	| reader |
	self checkTime.
	reader := YTextChangeReader on: self.
	reader read.
	delta := reader delta.
	unitDelta := reader unitDelta
]

{ #category : 'accessing' }
YTextEvent >> unitDelta [
	"Answer the same as delta, but count UTF-16 units, as web editors do."

	unitDelta ifNil: [ self readDeltas ].
	^ unitDelta
]
