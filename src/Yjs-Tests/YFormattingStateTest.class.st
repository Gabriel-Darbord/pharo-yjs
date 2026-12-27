"
I test which marks a YFormattingState keeps when a text has more of them than it wants to keep. Everything that it reads is newer than `before`.
"
Class {
	#name : 'YFormattingStateTest',
	#superclass : 'TestCase',
	#instVars : [
		'document',
		'before'
	],
	#category : 'Yjs-Tests-Whole library',
	#package : 'Yjs-Tests',
	#tag : 'Whole library'
}

{ #category : 'running' }
YFormattingStateTest >> color: aString from: start to: end [

	self text format: { ('color' -> aString) } asDictionary from: start to: end
]

{ #category : 'accessing' }
YFormattingStateTest >> numberOfLetters [

	^ 4 * YFormattingState maximumPassed
]

{ #category : 'running' }
YFormattingStateTest >> setUp [

	super setUp.
	document := YDocument new
		            isCollecting: false;
		            yourself.
	self text add: (String new: self numberOfLetters withAll: $x).
	before := YSnapshot of: document
]

{ #category : 'running' }
YFormattingStateTest >> stateBehind: anInteger [
	"Answer what is known about the color right behind so many letters, before the marks that stand there."

	| after reader count |
	after := YSnapshot of: document.
	reader := YFormattingReader
		          of: self text
		          from: before
		          to: after
		          authors: (YTextComparisonReader
				           of: self text
				           from: before
				           to: after
				           people: nil).
	count := 0.
	self text itemsDo: [ :item |
			count >= anInteger ifTrue: [ ^ reader stateOf: 'color' ].
			reader read: item.
			item isCountable ifTrue: [ count := count + item length ] ].
	^ reader stateOf: 'color'
]

{ #category : 'tests' }
YFormattingStateTest >> testForgetsRangesThatEnded [
	"One red range goes around many blue ones. It is the first mark, and it still holds."

	| state |
	self color: 'red' from: 1 to: self numberOfLetters.
	1 to: YFormattingState maximumPassed do: [ :index | self color: 'blue' from: 4 * index - 2 to: 4 * index - 1 ].
	state := self stateBehind: self numberOfLetters.
	self assert: (state mark says: 'red').
	self assert: (state passed first says: 'red').
	self assert: (state isInRangeOf: state passed first).
	self deny: state isShortened
]

{ #category : 'tests' }
YFormattingStateTest >> testIsShortened [
	"Too many ranges are open in the middle of the text. Behind the last one nothing is missing any more."

	| depth |
	depth := YFormattingState maximumPassed + 1.
	1 to: depth do: [ :index | self color: index printString from: index to: 2 * depth - index ].
	self deny: (self stateBehind: 10) isShortened.
	self assert: (self stateBehind: depth) isShortened.
	self color: 'red' from: self numberOfLetters to: self numberOfLetters.
	self deny: (self stateBehind: self numberOfLetters) isShortened
]

{ #category : 'accessing' }
YFormattingStateTest >> text [

	^ document getText: 'text'
]
