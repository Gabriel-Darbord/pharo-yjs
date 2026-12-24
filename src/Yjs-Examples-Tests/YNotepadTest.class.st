"
I type in the example, without a window.

"
Class {
	#name : 'YNotepadTest',
	#superclass : 'TestCase',
	#instVars : [
		'document',
		'awareness',
		'notepad',
		'waiting'
	],
	#category : 'Yjs-Examples-Tests-Tests',
	#package : 'Yjs-Examples-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
YNotepadTest >> finishWaiting [
	"Do what the process of the windows would do now."

	[ waiting isEmpty ] whileFalse: [ waiting removeFirst value ]
]

{ #category : 'running' }
YNotepadTest >> setUp [

	super setUp.
	document := YDocument new.
	(document getText: 'text') add: 'Hello'.
	awareness := YAwareness on: document.
	waiting := OrderedCollection new.
	notepad := YNotepad on: document awareness: awareness.
	notepad laterBlock: [ :block | waiting add: block ]
]

{ #category : 'private' }
YNotepadTest >> sharedText [

	^ document getText: 'text'
]

{ #category : 'running' }
YNotepadTest >> tearDown [

	notepad leave.
	super tearDown
]

{ #category : 'tests' }
YNotepadTest >> testLines [
	"Pharo ends a line in another way than the rest of the world."

	notepad text text: 'a' , String cr , 'b'.
	self assert: self sharedText string equals: 'a' , String lf , 'b'.
	self sharedText add: 'c'.
	self finishWaiting.
	self assert: notepad text text equals: 'a' , String cr , 'bc'
]

{ #category : 'tests' }
YNotepadTest >> testPage [
	"The page and the documents come from the same server."

	| server client |
	server := YNotepad serveOn: 0.
	[
		client := ZnClient new.
		self assert: ((client get: server pageUrl) includesSubstring: 'textarea').
		self assert: client response contentType equals: (ZnMimeType textHtml charSet: 'utf-8').
		client get: server pageUrl , 'other'.
		self assert: client response code equals: 404 ] ensure: [ server stop ]
]

{ #category : 'tests' }
YNotepadTest >> testPeople [

	| other |
	self assert: notepad people label equals: 'Here: Pharo'.
	other := YAwareness on: YDocument new.
	other localState: { ('user' -> 3) } asDictionary.
	awareness applyUpdate: other asUpdate.
	self finishWaiting.
	self assert: notepad people label equals: 'Here: Pharo, ?'.
	notepad leave.
	self assert: awareness localState equals: nil
]

{ #category : 'tests' }
YNotepadTest >> testShows [

	self assert: notepad text text equals: 'Hello'.
	self sharedText add: '!'.
	self assert: notepad text text equals: 'Hello'.
	self finishWaiting.
	self assert: notepad text text equals: 'Hello!'
]

{ #category : 'tests' }
YNotepadTest >> testTyping [

	notepad text text: 'Hello you'.
	self assert: self sharedText string equals: 'Hello you'
]

{ #category : 'tests' }
YNotepadTest >> testTypingBeforeOthersAreShown [
	"What others wrote and what was typed before it was shown are both kept."

	self sharedText insert: 'Oh! ' at: 1.
	notepad text text: 'Hello you'.
	self assert: self sharedText string equals: 'Oh! Hello you'.
	self finishWaiting.
	self assert: notepad text text equals: 'Oh! Hello you'.
	self assert: self sharedText string equals: 'Oh! Hello you'
]
