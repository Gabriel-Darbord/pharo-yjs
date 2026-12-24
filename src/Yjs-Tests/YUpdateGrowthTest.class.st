"
I test that a document never grows by more than what a YUpdateGrowth tells before.
"
Class {
	#name : 'YUpdateGrowthTest',
	#superclass : 'TestCase',
	#instVars : [
		'document',
		'sender'
	],
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'asserting' }
YUpdateGrowthTest >> assertGrowthAfter: aBlock [

	| pair |
	pair := self growthAfter: aBlock.
	self assert: pair first >= pair second
]

{ #category : 'running' }
YUpdateGrowthTest >> growthAfter: aBlock [
	"Let the sender change something, and give its update to the document. Answer how much this could make it grow, and how much it did."

	| update growth size |
	sender transact: aBlock.
	update := sender asUpdateSince: document stateVectorBytes.
	growth := update size + (YUpdateGrowth of: (YUpdate fromBytes: update) in: document).
	size := document asUpdate size.
	document applyUpdate: update.
	^ {
		  growth.
		  (document asUpdate size - size) }
]

{ #category : 'running' }
YUpdateGrowthTest >> setUp [

	super setUp.
	document := YDocument new.
	sender := YDocument new
]

{ #category : 'tests' }
YUpdateGrowthTest >> testCutItems [

	| text |
	text := sender getText: 'text'.
	self assertGrowthAfter: [ text add: (String new: 100 withAll: $a) ].
	self assertGrowthAfter: [ 90 to: 10 by: -10 do: [ :index | text removeAt: index ] ].
	self assertGrowthAfter: [ 80 to: 5 by: -10 do: [ :index | text insert: 'b' at: index ] ]
]

{ #category : 'tests' }
YUpdateGrowthTest >> testDeletedType [
	"The elements were written by many clients, so each deletion is told on its own."

	| list |
	list := (sender getArray: 'root') add: YArray new.
	1 to: 50 do: [ :index |
			sender clientId: 1000000 + index.
			list add: index ].
	self assertGrowthAfter: [ ].
	self assertGrowthAfter: [ (sender getArray: 'root') removeFirst ]
]

{ #category : 'tests' }
YUpdateGrowthTest >> testDocumentIsNotChanged [

	| update bytes |
	(document getText: 'text') add: 'abc'.
	sender applyUpdate: document asUpdate.
	(sender getText: 'text') removeAt: 2.
	(sender getMap: 'map') at: 'key' put: 1.
	update := YUpdate fromBytes: sender asUpdate.
	bytes := document asUpdate.
	YUpdateGrowth of: update in: document.
	self assert: document asUpdate equals: bytes.
	self assert: document roots size equals: 1
]

{ #category : 'tests' }
YUpdateGrowthTest >> testReplacedType [
	"A new value at a key deletes the old one with all that is in it. The update does not say so."

	| map list |
	map := sender getMap: 'map'.
	list := map at: 'key' put: YArray new.
	1 to: 50 do: [ :index |
			sender clientId: 1000000 + index.
			list add: index ].
	self assertGrowthAfter: [ ].
	self assertGrowthAfter: [ map at: 'key' put: 1 ]
]

{ #category : 'tests' }
YUpdateGrowthTest >> testWhatWaits [
	"With a small update comes what waited for it."

	| updates text |
	updates := OrderedCollection new.
	sender whenUpdatedDo: [ :event | updates add: event update ].
	text := sender getText: 'text'.
	text add: (String new: 100 withAll: $a).
	document applyUpdate: updates last.
	text add: 'b'.
	sender transact: [ 90 to: 10 by: -10 do: [ :index | text removeAt: index ] ].
	text add: 'c'.
	document applyUpdate: updates last.
	self assertGrowthAfter: [ ].
	self deny: document isWaiting
]
