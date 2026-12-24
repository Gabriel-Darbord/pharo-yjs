"
I test the history of a document that is written down from the moment when a YHistory was made.
"
Class {
	#name : 'YHistoryTest',
	#superclass : 'TestCase',
	#instVars : [
		'document',
		'text',
		'history'
	],
	#category : 'Yjs-Tests-Whole library',
	#package : 'Yjs-Tests',
	#tag : 'Whole library'
}

{ #category : 'running' }
YHistoryTest >> setUp [

	super setUp.
	document := YDocument new.
	text := document getText: 'text'.
	text add: 'a'.
	history := YHistory of: document
]

{ #category : 'tests' }
YHistoryTest >> testDocumentAt [

	text add: 'b'.
	text removeAt: 1.
	self assert: history size equals: 2.
	self assert: (self textAt: 0) equals: 'a'.
	self assert: (self textAt: 1) equals: 'ab'.
	self assert: (self textAt: 2) equals: 'b'.
	self assert: ((history documentAfter: history entries first) getText: 'text') string equals: 'ab'
]

{ #category : 'tests' }
YHistoryTest >> testEntry [

	| other entry |
	other := YDocument fromUpdate: document asUpdate.
	(other getText: 'text') add: 'b'.
	document applyUpdate: other asUpdate origin: 'elsewhere'.
	entry := history entries first.
	self assert: entry origin equals: 'elsewhere'.
	self assert: entry clients asArray equals: { other clientId }.
	self assert: entry time <= DateAndTime now
]

{ #category : 'tests' }
YHistoryTest >> testLimit [

	history limit: 4.
	'bcdefghij' do: [ :each | text add: each ].
	self assert: (history size between: 4 and: 5).
	self assert: (self textAt: history size) equals: 'abcdefghij'.
	self assert: (self textAt: 0) equals: ('abcdefghij' allButLast: history size)
]

{ #category : 'tests' }
YHistoryTest >> testStop [

	text add: 'b'.
	history stop.
	text add: 'c'.
	self assert: history size equals: 1.
	self assert: (self textAt: 1) equals: 'ab'
]

{ #category : 'private' }
YHistoryTest >> textAt: anInteger [

	^ ((history documentAt: anInteger) getText: 'text') string
]
