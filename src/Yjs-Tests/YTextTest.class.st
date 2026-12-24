"
I follow `y-text.tests.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns), and test the translation between characters and UTF-16 units.
"
Class {
	#name : 'YTextTest',
	#superclass : 'YTestCase',
	#instVars : [
		'document',
		'text'
	],
	#category : 'Yjs-Tests-Counterparts',
	#package : 'Yjs-Tests',
	#tag : 'Counterparts'
}

{ #category : 'accessing' }
YTextTest >> bold [

	^ { ('bold' -> true) } asDictionary
]

{ #category : 'accessing' }
YTextTest >> deltaOf: aString [

	^ YDelta fromJsonValue: (YJsonReader valueFrom: aString)
]

{ #category : 'private' }
YTextTest >> growthOf: aBlock [
	"aBlock changes a text with so many letters, and answers a block. Answer how many times as much memory that block takes for 8000 letters as for 2000. It is about 4 when each letter costs the same, and 16 when each letter copies the whole text."

	| taken |
	taken := #( 2000 8000 ) collect: [ :length |
			         | measured before |
			         document := YDocument new.
			         text := document getText: 'text'.
			         text add: (String new: length withAll: $a).
			         measured := aBlock value: length.
			         before := self takenBytes.
			         measured value.
			         self takenBytes - before ].
	^ taken last / taken first
]

{ #category : 'private' }
YTextTest >> growthOfUpdateWith: aBlock [
	"Answer the growth of the memory to apply the changes that aBlock makes in a text."

	^ self growthOf: [ :length |
			  | copy update |
			  copy := YDocument fromUpdate: document asUpdate.
			  document transact: [ aBlock value: length ].
			  update := document asUpdate.
			  [ copy applyUpdate: update ] ]
]

{ #category : 'tests - structure' }
YTextTest >> itemsOf: aText [

	| count |
	count := 0.
	aText itemsDo: [ :each | count := count + 1 ].
	^ count
]

{ #category : 'data' }
YTextTest >> pageDelta [

	^ '[{"insert":"Thomas'' section"},{"insert":"\n","attributes":{"block-id":"block-61ae80ac-a469-4eae-bac9-3b6a2c380118"}},{"insert":"\n","attributes":{"block-id":"block-d265d93f-1cc7-40ee-bb58-8270fca2619f"}},{"insert":"123"},{"insert":"\n","attributes":{"block-id":"block-592a7bee-76a3-4e28-9c25-7a84344f8813","list":{"list":"toggled","toggle-id":"list-66xfft"}}},{"insert":"456"},{"insert":"\n","attributes":{"indent":1,"block-id":"block-3ee2bd70-b97f-45b2-9115-f1e8910235b1","list":{"list":"toggled","toggle-id":"list-6vh0t0"}}},{"insert":"789"},{"insert":"\n","attributes":{"indent":1,"block-id":"block-78150cf3-9bb5-4dea-a6f5-0ce1d2a98b9c","list":{"list":"toggled","toggle-id":"list-7jr0l2"}}},{"insert":"901"},{"insert":"\n","attributes":{"indent":1,"block-id":"block-13c6416f-f522-41d5-9fd4-ce4eb1cde5ba","list":{"list":"toggled","toggle-id":"list-7uk8qu"}}},{"insert":{"slash_command":{"id":"doc_94zq-2436","sessionId":"nkwc70p2j","replace":"/"}}},{"insert":"\n","attributes":{"block-id":"block-8a1d2bb6-23c2-4bcf-af3c-3919ffea1697"}},{"insert":"\n\n","attributes":{"table-col":{"width":"150"}}},{"insert":"\n","attributes":{"table-col":{"width":"150"}}},{"insert":"\n","attributes":{"block-id":"block-84ec3ea4-da6a-4e03-b430-0e5f432936a9","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-blmd4s","cell":"cell-m0u5za"},"row":"row-blmd4s","cell":"cell-m0u5za","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-83144ca8-aace-401e-8aa5-c05928a8ccf0","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-blmd4s","cell":"cell-1v8s8t"},"row":"row-blmd4s","cell":"cell-1v8s8t","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-9a493387-d27f-4b58-b2f7-731dfafda32a","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-blmd4s","cell":"cell-126947"},"row":"row-blmd4s","cell":"cell-126947","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-3484f86e-ae42-440f-8de6-857f0d8011ea","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-hmmljo","cell":"cell-wvutl9"},"row":"row-hmmljo","cell":"cell-wvutl9","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-d4e0b741-9dea-47a5-85e1-4ded0efbc89d","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-hmmljo","cell":"cell-nkablr"},"row":"row-hmmljo","cell":"cell-nkablr","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-352f0d5a-d1b9-422f-b136-4bacefd00b1a","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-hmmljo","cell":"cell-n8xtd0"},"row":"row-hmmljo","cell":"cell-n8xtd0","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-95823e57-f29c-44cf-a69d-2b4494b7144b","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-ev4xwq","cell":"cell-ua9bvu"},"row":"row-ev4xwq","cell":"cell-ua9bvu","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-cde5c027-15d3-4780-9e76-1e1a9d97a8e8","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-ev4xwq","cell":"cell-7bwuvk"},"row":"row-ev4xwq","cell":"cell-7bwuvk","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-11a23ed4-b04d-4e45-8065-8120889cd4a4","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-ev4xwq","cell":"cell-aouka5"},"row":"row-ev4xwq","cell":"cell-aouka5","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-15b4483c-da98-4ded-91d3-c3d6ebc82582"}},{"insert":{"divider":true}},{"insert":"\n","attributes":{"block-id":"block-68552c8e-b57b-4f4a-9f36-6cc1ef6b3461"}},{"insert":"jklasjdf"},{"insert":"\n","attributes":{"block-id":"block-c8b2df7d-8ec5-4dd4-81f1-8d8efc40b1b4","list":{"list":"toggled","toggle-id":"list-9ss39s"}}},{"insert":"asdf"},{"insert":"\n","attributes":{"block-id":"block-4f252ceb-14da-49ae-8cbd-69a701d18e2a","list":{"list":"toggled","toggle-id":"list-uvo013"}}},{"insert":"adg"},{"insert":"\n","attributes":{"block-id":"block-ccb9b72e-b94d-45a0-aae4-9b0a1961c533","list":{"list":"toggled","toggle-id":"list-k53iwe"}}},{"insert":"asdfasdfasdf"},{"insert":"\n","attributes":{"block-id":"block-ccb9b72e-b94d-45a0-aae4-9b0a1961c533","list":{"list":"none"},"indent":1}},{"insert":"asdf"},{"insert":"\n","attributes":{"block-id":"block-f406f76d-f338-4261-abe7-5c9131f7f1ad","list":{"list":"toggled","toggle-id":"list-en86ur"}}},{"insert":"\n","attributes":{"block-id":"block-be18141c-9b6b-434e-8fd0-2c214437d560"}},{"insert":"\n","attributes":{"block-id":"block-36922db3-4af5-48a1-9ea4-0788b3b5d7cf"}},{"insert":{"table_content":true}},{"insert":" "},{"insert":{"slash_command":{"id":"doc_94zq-2436","sessionId":"hiyrt6fny","replace":"/"}}},{"insert":"\n","attributes":{"block-id":"block-9d6566a1-be55-4e20-999a-b990bc15e143"}},{"insert":"\n","attributes":{"block-id":"block-4b545085-114d-4d07-844c-789710ec3aab","layout":"12d887e1-d1a2-4814-a1a3-0c904e950b46_1185cd29-ef1b-45d5-8fda-51a70b704e64","layout-width":"0.25"}},{"insert":"\n","attributes":{"block-id":"block-4d3f2321-33d1-470e-9b7c-d5a683570148","layout":"12d887e1-d1a2-4814-a1a3-0c904e950b46_75523ea3-c67f-4f5f-a85f-ac7c8fc0a992","layout-width":"0.5"}},{"insert":"\n","attributes":{"block-id":"block-4c7ae1e6-758e-470f-8d7c-ae0325e4ee8a","layout":"12d887e1-d1a2-4814-a1a3-0c904e950b46_54c740ef-fd7b-48c6-85aa-c14e1bfc9297","layout-width":"0.25"}},{"insert":"\n","attributes":{"block-id":"block-2d6ff0f4-ff00-42b7-a8e2-b816463d8fb5"}},{"insert":{"divider":true}},{"insert":"\n","attributes":{"table-col":{"width":"150"}}},{"insert":"\n","attributes":{"table-col":{"width":"154"}}},{"insert":"\n","attributes":{"table-col":{"width":"150"}}},{"insert":"\n","attributes":{"block-id":"block-38545d56-224b-464c-b779-51fcec24dbbf","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-q0qfck","cell":"cell-hmapv4"},"row":"row-q0qfck","cell":"cell-hmapv4","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-d413a094-5f52-4fd4-a4aa-00774f6fdb44","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-q0qfck","cell":"cell-c0czb2"},"row":"row-q0qfck","cell":"cell-c0czb2","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-ff855cbc-8871-4e0a-9ba7-de0c1c2aa585","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-q0qfck","cell":"cell-hcpqmm"},"row":"row-q0qfck","cell":"cell-hcpqmm","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-4841e6ee-fef8-4473-bf04-f5ba62db17f0","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-etopyl","cell":"cell-0io73v"},"row":"row-etopyl","cell":"cell-0io73v","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-adeec631-d4fe-4f38-9d5e-e67ba068bd24","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-etopyl","cell":"cell-gt2waa"},"row":"row-etopyl","cell":"cell-gt2waa","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-d38a7308-c858-4ce0-b1f3-0f9092384961","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-etopyl","cell":"cell-os9ksy"},"row":"row-etopyl","cell":"cell-os9ksy","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-a9df6568-1838-40d1-9d16-3c073b6ce169","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-hbx9ri"},"row":"row-0jwjg3","cell":"cell-hbx9ri","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-e26a0cf2-fe62-44a5-a4ca-8678a56d62f1","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-yg5m2w"},"row":"row-0jwjg3","cell":"cell-yg5m2w","rowspan":"1","colspan":"1"}},{"insert":"a"},{"insert":"\n","attributes":{"block-id":"block-bfbc5ac2-7417-44b9-9aa5-8e36e4095627","list":{"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2","list":"ordered"},"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2"}},{"insert":"b"},{"insert":"\n","attributes":{"block-id":"block-f011c089-6389-47c0-8396-7477a29aa56f","list":{"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2","list":"ordered"},"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2"}},{"insert":"c"},{"insert":"\n","attributes":{"block-id":"block-4497788d-1e02-4fd5-a80a-48b61a6185cb","list":{"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2","list":"ordered"},"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2"}},{"insert":"d"},{"insert":"\n","attributes":{"block-id":"block-5d73a2c7-f98b-47c7-a3f5-0d8527962b02","list":{"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2","list":"ordered"},"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2"}},{"insert":"e"},{"insert":"\n","attributes":{"block-id":"block-bfda76ee-ffdd-45db-a22e-a6707e11cf68","list":{"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2","list":"ordered"},"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2"}},{"insert":"d"},{"insert":"\n","attributes":{"block-id":"block-35242e64-a69d-4cdb-bd85-2a93766bfab4","list":{"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2","list":"ordered"},"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2"}},{"insert":"f"},{"insert":"\n","attributes":{"block-id":"block-8baa22c8-491b-4f1b-9502-44179d5ae744","list":{"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2","list":"ordered"},"rowspan":"1","colspan":"1","row":"row-0jwjg3","cell":"cell-1azhl2"}},{"insert":"\n","attributes":{"block-id":"block-7fa64af0-6974-4205-8cee-529f8bd46852"}},{"insert":{"divider":true}},{"insert":"Brandon''s Section"},{"insert":"\n","attributes":{"header":2,"block-id":"block-cf49462c-2370-48ff-969d-576cb32c39a1"}},{"insert":"\n","attributes":{"block-id":"block-30ef8361-0dd6-4eee-b4eb-c9012d0e9070"}},{"insert":{"slash_command":{"id":"doc_94zq-2436","sessionId":"x9x08o916","replace":"/"}}},{"insert":"\n","attributes":{"block-id":"block-166ed856-cf8c-486a-9365-f499b21d91b3"}},{"insert":{"divider":true}},{"insert":"\n","attributes":{"row":"row-kssn15","rowspan":"1","colspan":"1","block-id":"block-e8079594-4559-4259-98bb-da5280e2a692","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-kssn15","cell":"cell-qxbksf"},"cell":"cell-qxbksf"}},{"insert":"\n","attributes":{"block-id":"block-70132663-14cc-4701-b5c5-eb99e875e2bd","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-kssn15","cell":"cell-lsohbx"},"cell":"cell-lsohbx","row":"row-kssn15","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-47a3899c-e3c5-4a7a-a8c4-46e0ae73a4fa","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-kssn15","cell":"cell-hner9k"},"cell":"cell-hner9k","row":"row-kssn15","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-0f9e650a-7841-412e-b4f2-5571b6d352c2","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-juxwc0","cell":"cell-ei4yqp"},"cell":"cell-ei4yqp","row":"row-juxwc0","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-53a158a9-8c82-4c82-9d4e-f5298257ca43","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-juxwc0","cell":"cell-25pf5x"},"cell":"cell-25pf5x","row":"row-juxwc0","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-da8ba35e-ce6e-4518-8605-c51d781eb07a","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-juxwc0","cell":"cell-m8reor"},"cell":"cell-m8reor","row":"row-juxwc0","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-2dce37c7-2978-4127-bed0-9549781babcb","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-ot4wy5","cell":"cell-dinh0i"},"cell":"cell-dinh0i","row":"row-ot4wy5","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-7b593f8c-4ea3-44b4-8ad9-4a0abffe759b","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-ot4wy5","cell":"cell-d115b2"},"cell":"cell-d115b2","row":"row-ot4wy5","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-272c28e6-2bde-4477-9d99-ce35b3045895","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-ot4wy5","cell":"cell-fuapvo"},"cell":"cell-fuapvo","row":"row-ot4wy5","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-fbf23cab-1ce9-4ede-9953-f2f8250004cf"}},{"insert":"\n","attributes":{"block-id":"block-c3fbb8c9-495c-40b0-b0dd-f6e33dd64b1b"}},{"insert":"\n","attributes":{"block-id":"block-3417ad09-92a3-4a43-b5db-6dbcb0f16db4"}},{"insert":"\n","attributes":{"block-id":"block-b9eacdce-4ba3-4e66-8b69-3eace5656057"}},{"insert":"Dan Gornstein"},{"insert":"\n","attributes":{"block-id":"block-d7c6ae0d-a17c-433e-85fd-5efc52b587fb","header":1}},{"insert":"\n","attributes":{"block-id":"block-814521bd-0e14-4fbf-b332-799c6452a624"}},{"insert":"aaa"},{"insert":"\n","attributes":{"block-id":"block-6aaf4dcf-dc21-45c6-b723-afb25fe0f498","list":{"list":"toggled","toggle-id":"list-idl93b"}}},{"insert":"bb"},{"insert":"\n","attributes":{"indent":1,"block-id":"block-3dd75392-fa50-4bfb-ba6b-3b7d6bd3f1a1","list":{"list":"toggled","toggle-id":"list-mrq7j2"}}},{"insert":"ccc"},{"insert":"\n","attributes":{"block-id":"block-2528578b-ecda-4f74-9fd7-8741d72dc8b3","indent":2,"list":{"list":"toggled","toggle-id":"list-liu7dl"}}},{"insert":"\n","attributes":{"block-id":"block-18bf68c3-9ef3-4874-929c-9b6bb1a00325"}},{"insert":"\n","attributes":{"table-col":{"width":"150"}}},{"insert":"\n","attributes":{"table-col":{"width":"150"}}},{"insert":"\n","attributes":{"table-col":{"width":"150"}}},{"insert":"\n","attributes":{"block-id":"block-d44e74b4-b37f-48e0-b319-6327a6295a57","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-si1nah","cell":"cell-cpybie"},"row":"row-si1nah","cell":"cell-cpybie","rowspan":"1","colspan":"1"}},{"insert":"aaa"},{"insert":"\n","attributes":{"block-id":"block-3e545ee9-0c9a-42d7-a4d0-833edb8087f3","list":{"rowspan":"1","colspan":"1","row":"row-si1nah","cell":"cell-cpybie","list":"toggled","toggle-id":"list-kjl2ik"},"rowspan":"1","colspan":"1","row":"row-si1nah","cell":"cell-cpybie"}},{"insert":"bb"},{"insert":"\n","attributes":{"indent":1,"block-id":"block-5f1225ad-370f-46ab-8f1e-18b277b5095f","list":{"rowspan":"1","colspan":"1","row":"row-si1nah","cell":"cell-cpybie","list":"toggled","toggle-id":"list-eei1x5"},"rowspan":"1","colspan":"1","row":"row-si1nah","cell":"cell-cpybie"}},{"insert":"ccc"},{"insert":"\n","attributes":{"indent":2,"block-id":"block-a77fdc11-ad24-431b-9ca2-09e32db94ac2","list":{"rowspan":"1","colspan":"1","row":"row-si1nah","cell":"cell-cpybie","list":"toggled","toggle-id":"list-30us3c"},"rowspan":"1","colspan":"1","row":"row-si1nah","cell":"cell-cpybie"}},{"insert":"\n","attributes":{"block-id":"block-d44e74b4-b37f-48e0-b319-6327a6295a57","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-si1nah","cell":"cell-cpybie"},"row":"row-si1nah","cell":"cell-cpybie","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-2c274c8a-757d-4892-8db8-1a7999f7ab51","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-si1nah","cell":"cell-al1z64"},"row":"row-si1nah","cell":"cell-al1z64","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-85931afe-1879-471c-bb4b-89e7bd517fe9","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-si1nah","cell":"cell-q186pb"},"row":"row-si1nah","cell":"cell-q186pb","rowspan":"1","colspan":"1"}},{"insert":"asdfasdfasdf"},{"insert":"\n","attributes":{"block-id":"block-6e0522e8-c1eb-4c07-98df-2b07c533a139","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-7x2d1o","cell":"cell-6eid2t"},"row":"row-7x2d1o","cell":"cell-6eid2t","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-4b3d0bd0-9175-45e9-955c-e8164f4b5376","row":"row-7x2d1o","cell":"cell-m1alad","rowspan":"1","colspan":"1","list":{"rowspan":"1","colspan":"1","row":"row-7x2d1o","cell":"cell-m1alad","list":"ordered"}}},{"insert":"asdfasdfasdf"},{"insert":"\n","attributes":{"block-id":"block-08610089-cb05-4366-bb1e-a0787d5b11bf","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-7x2d1o","cell":"cell-dm1l2p"},"row":"row-7x2d1o","cell":"cell-dm1l2p","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-c22b5125-8df3-432f-bd55-5ff456e41b4e","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-o0ujua","cell":"cell-82g0ca"},"row":"row-o0ujua","cell":"cell-82g0ca","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-7c6320e4-acaf-4ab4-8355-c9b00408c9c1","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-o0ujua","cell":"cell-wv6ozp"},"row":"row-o0ujua","cell":"cell-wv6ozp","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-d1bb7bed-e69e-4807-8d20-2d28fef8d08f","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-o0ujua","cell":"cell-ldt53x"},"row":"row-o0ujua","cell":"cell-ldt53x","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-28f28cb8-51a2-4156-acf9-2380e1349745"}},{"insert":{"divider":true}},{"insert":"\n","attributes":{"block-id":"block-a1193252-c0c8-47fe-b9f6-32c8b01a1619"}},{"insert":"\n","attributes":{"table-col":{"width":"150"}}},{"insert":"\n\n","attributes":{"table-col":{"width":"150"}}},{"insert":"/This is a test."},{"insert":"\n","attributes":{"block-id":"block-14188df0-a63f-4317-9a6d-91b96a7ac9fe","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-5ixdvv","cell":"cell-9tgyed"},"row":"row-5ixdvv","cell":"cell-9tgyed","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-7e5ba2af-9903-457d-adf4-2a79be81d823","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-5ixdvv","cell":"cell-xc56e9"},"row":"row-5ixdvv","cell":"cell-xc56e9","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-eb6cad93-caf7-4848-8adf-415255139268","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-5ixdvv","cell":"cell-xrze3u"},"row":"row-5ixdvv","cell":"cell-xrze3u","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-5bb547a2-6f71-4624-80c7-d0e1318c81a2","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-xbzv98","cell":"cell-lie0ng"},"row":"row-xbzv98","cell":"cell-lie0ng","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-b506de0d-efb6-4bd7-ba8e-2186cc57903e","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-xbzv98","cell":"cell-s9sow1"},"row":"row-xbzv98","cell":"cell-s9sow1","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-42d2ad20-5521-40e3-a88d-fe6906176e61","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-xbzv98","cell":"cell-nodtcj"},"row":"row-xbzv98","cell":"cell-nodtcj","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-7d3e4216-3f68-4dd6-bc77-4a9fad4ba008","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-5bqfil","cell":"cell-c8c0f3"},"row":"row-5bqfil","cell":"cell-c8c0f3","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-6671f221-551e-47fb-9b7d-9043b6b12cdc","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-5bqfil","cell":"cell-jvxxif"},"row":"row-5bqfil","cell":"cell-jvxxif","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-51e3161b-0437-4fe3-ac4f-129a93a93fc3","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-5bqfil","cell":"cell-rmjpze"},"row":"row-5bqfil","cell":"cell-rmjpze","rowspan":"1","colspan":"1"}},{"insert":"\n","attributes":{"block-id":"block-21099df0-afb2-4cd3-834d-bb37800eb06a"}}]'
]

{ #category : 'running' }
YTextTest >> setUp [

	super setUp.
	document := YDocument new.
	text := document getText: 'text'
]

{ #category : 'data' }
YTextTest >> tableDelta [

	^ '[{"attributes":{"block-id":"block-28eea923-9cbb-4b6f-a950-cf7fd82bc087"},"insert":"\n"},{"attributes":{"table-col":{"width":"150"}},"insert":"\n\n\n"},{"attributes":{"block-id":"block-9144be72-e528-4f91-b0b2-82d20408e9ea","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-6kv2ls","cell":"cell-apba4k"},"row":"row-6kv2ls","cell":"cell-apba4k","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-639adacb-1516-43ed-b272-937c55669a1c","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-6kv2ls","cell":"cell-a8qf0r"},"row":"row-6kv2ls","cell":"cell-a8qf0r","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-6302ca4a-73a3-4c25-8c1e-b542f048f1c6","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-6kv2ls","cell":"cell-oi9ikb"},"row":"row-6kv2ls","cell":"cell-oi9ikb","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-ceeddd05-330e-4f86-8017-4a3a060c4627","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-d1sv2g","cell":"cell-dt6ks2"},"row":"row-d1sv2g","cell":"cell-dt6ks2","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-37b19322-cb57-4e6f-8fad-0d1401cae53f","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-d1sv2g","cell":"cell-qah2ay"},"row":"row-d1sv2g","cell":"cell-qah2ay","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-468a69b5-9332-450b-9107-381d593de249","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-d1sv2g","cell":"cell-fpcz5a"},"row":"row-d1sv2g","cell":"cell-fpcz5a","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-26b1d252-9b2e-4808-9b29-04e76696aa3c","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-pflz90","cell":"cell-zrhylp"},"row":"row-pflz90","cell":"cell-zrhylp","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-6af97ba7-8cf9-497a-9365-7075b938837b","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-pflz90","cell":"cell-s1q9nt"},"row":"row-pflz90","cell":"cell-s1q9nt","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-107e273e-86bc-44fd-b0d7-41ab55aca484","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-pflz90","cell":"cell-20b0j9"},"row":"row-pflz90","cell":"cell-20b0j9","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-38161f9c-6f6d-44c5-b086-54cc6490f1e3"},"insert":"\n"},{"insert":"Content after table"},{"attributes":{"block-id":"block-15630542-ef45-412d-9415-88f0052238ce"},"insert":"\n"}]'
]

{ #category : 'data' }
YTextTest >> tableDeltaWithList [

	^ '[{"attributes":{"block-id":"block-28eea923-9cbb-4b6f-a950-cf7fd82bc087"},"insert":"\n"},{"attributes":{"table-col":{"width":"150"}},"insert":"\n\n\n"},{"attributes":{"block-id":"block-9144be72-e528-4f91-b0b2-82d20408e9ea","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-6kv2ls","cell":"cell-apba4k"},"row":"row-6kv2ls","cell":"cell-apba4k","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-639adacb-1516-43ed-b272-937c55669a1c","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-6kv2ls","cell":"cell-a8qf0r"},"row":"row-6kv2ls","cell":"cell-a8qf0r","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-6302ca4a-73a3-4c25-8c1e-b542f048f1c6","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-6kv2ls","cell":"cell-oi9ikb"},"row":"row-6kv2ls","cell":"cell-oi9ikb","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-ceeddd05-330e-4f86-8017-4a3a060c4627","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-d1sv2g","cell":"cell-dt6ks2"},"row":"row-d1sv2g","cell":"cell-dt6ks2","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-37b19322-cb57-4e6f-8fad-0d1401cae53f","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-d1sv2g","cell":"cell-qah2ay"},"row":"row-d1sv2g","cell":"cell-qah2ay","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-468a69b5-9332-450b-9107-381d593de249","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-d1sv2g","cell":"cell-fpcz5a"},"row":"row-d1sv2g","cell":"cell-fpcz5a","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-26b1d252-9b2e-4808-9b29-04e76696aa3c","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-pflz90","cell":"cell-zrhylp"},"row":"row-pflz90","cell":"cell-zrhylp","rowspan":"1","colspan":"1"},"insert":"\n"},{"attributes":{"block-id":"block-6af97ba7-8cf9-497a-9365-7075b938837b","table-cell-line":{"rowspan":"1","colspan":"1","row":"row-pflz90","cell":"cell-s1q9nt"},"row":"row-pflz90","cell":"cell-s1q9nt","rowspan":"1","colspan":"1"},"insert":"\n"},{"insert":"\n","attributes":{"list":{"rowspan":"1","colspan":"1","row":"row-pflz90","cell":"cell-20b0j9","list":"bullet"},"block-id":"block-107e273e-86bc-44fd-b0d7-41ab55aca484","row":"row-pflz90","cell":"cell-20b0j9","rowspan":"1","colspan":"1"}},{"attributes":{"block-id":"block-38161f9c-6f6d-44c5-b086-54cc6490f1e3"},"insert":"\n"},{"insert":"Content after table"},{"attributes":{"block-id":"block-15630542-ef45-412d-9415-88f0052238ce"},"insert":"\n"}]'
]

{ #category : 'private' }
YTextTest >> takenBytes [
	"Answer how many bytes all objects took that this image ever made."

	^ Smalltalk vm parameterAt: 34
]

{ #category : 'tests' }
YTextTest >> testAttributeNameThatJavaScriptLoses [
	"Yjs formatted `abc` with the attributes `__proto__` and `x`. The mark is in the document, but no delta tells of it."

	| update read deltas |
	update := ByteArray readHexFrom:
		          '0105010006010174095f5f70726f746f5f5f077b2262223a317d8601000178013184010103616263860104095f5f70726f746f5f5f046e756c6c8601050178046e756c6c00'.
	read := document getText: 't'.
	deltas := OrderedCollection new.
	read whenChangedDo: [ :event | deltas add: event delta ].
	document applyUpdate: update.
	deltas
		add: read asDelta;
		add: read copy asDelta.
	self assert: deltas size equals: 3.
	deltas do: [ :each | self assert: each isDelta: '[{"insert":"abc","attributes":{"x":1}}]' ].
	self assert: document asUpdate equals: update.
	self should: [ text insert: 'a' at: 1 attributes: { ('__proto__' -> 1) } asDictionary ] raise: YValueError
]

{ #category : 'tests - embedded objects' }
YTextTest >> testAttributesOfEmbed [

	text insert: 'ab' at: 1 attributes: self bold.
	text insert: { ('image' -> 'imageSrc.png') } asDictionary at: 2 attributes: { ('width' -> 100) } asDictionary.
	self
		assert: text asDelta
		isDelta:
		'[{"insert":"a","attributes":{"bold":true}},{"insert":{"image":"imageSrc.png"},"attributes":{"width":100}},{"insert":"b","attributes":{"bold":true}}]'
]

{ #category : 'tests' }
YTextTest >> testChangeTo [
	"Only what differs is changed, so the text of others at the same time stays."

	| here there |
	here := YDocument new.
	(here getText: 'text') add: 'Hello world'.
	there := YDocument fromUpdate: here asUpdate.
	(here getText: 'text') changeTo: 'Hello big world'.
	(there getText: 'text') changeTo: 'Hello world!'.
	here applyUpdate: there asUpdate.
	there applyUpdate: here asUpdate.
	self assert: (here getText: 'text') string equals: 'Hello big world!'.
	self assert: (there getText: 'text') string equals: 'Hello big world!'
]

{ #category : 'tests' }
YTextTest >> testChangeToAnyText [

	{
		'abc'.
		''.
		'aaa'.
		'aa'.
		'aaaa'.
		'baab'.
		'bab'.
		'xbabx'.
		('x' , (Character value: 16r1F600) asString).
		'x'.
		'x' } do: [ :each |
			text changeTo: each.
			self assert: text string equals: each ]
]

{ #category : 'tests' }
YTextTest >> testChangeToKeepsEmbeds [

	text add: 'ab'.
	text insert: { ('image' -> 'a.png') } asDictionary at: 2.
	text
		changeTo: 'xab';
		changeTo: 'xab!'.
	self assert: text size equals: 5.
	self assert: text string equals: 'xab!'.
	self assert: (text at: 3) isDictionary
]

{ #category : 'tests - characters' }
YTextTest >> testCharactersOfTwoUnits [
	"Positions count characters, and the change that goes to JavaScript counts units."

	| characters units |
	text whenChangedDo: [ :event |
			characters := event delta.
			units := event unitDelta ].
	text add: (String streamContents: [ :stream | stream << 'a' << self robot << 'b' ]).
	self assert: text size equals: 3.
	self assert: text length equals: 4.
	self assert: (text at: 2) equals: self robot first.
	text insert: 'x' at: 3.
	self assert: text string equals: (String streamContents: [ :stream | stream << 'a' << self robot << 'xb' ]).
	self assert: characters isDelta: '[{"retain":2},{"insert":"x"}]'.
	self assert: units isDelta: '[{"retain":3},{"insert":"x"}]'.
	text removeAt: 2.
	self assert: text string equals: 'axb'.
	self assert: characters isDelta: '[{"retain":1},{"delete":1}]'.
	self assert: units isDelta: '[{"retain":1},{"delete":2}]'
]

{ #category : 'tests - characters' }
YTextTest >> testCollectionMessages [

	text add: 'Hello'.
	self assert: text size equals: 5.
	self assert: (text at: 2) equals: $e.
	self assert: (text copyFrom: 2 to: 3) equals: 'el'.
	self assert: text , '!' equals: 'Hello!'.
	self assert: (text includes: $H).
	self assert: (text occurrencesOf: $l) equals: 2.
	self assert: (text select: [ :each | each isVowel ]) asArray equals: #( $e $o ).
	text replaceFrom: 1 to: 1 with: 'J'.
	self assert: text string equals: 'Jello'.
	self should: [ text at: 9 ] raise: SubscriptOutOfBounds.
	self should: [ text insert: 'x' at: 9 ] raise: SubscriptOutOfBounds.
	text removeAll.
	self assertEmpty: text
]

{ #category : 'tests - long texts' }
YTextTest >> testCutTextWithPairs [
	"Each part knows how many characters it has, also when the cut went through a character."

	| content rest whole |
	whole := String streamContents: [ :stream |
			         stream
				         << 'ab';
				         nextPut: (Character value: 16r1F600);
				         << 'cdefgh' ].
	1 to: 9 do: [ :index |
			content := YContentString units: (YUtf16 unitsFrom: whole).
			rest := content splitAt: index.
			self assert: content length equals: index.
			self assert: rest length equals: 10 - index.
			self assert: content characterLength equals: content string size.
			self assert: rest characterLength equals: rest string size.
			self assert: content string , rest string = whole equals: index ~= 3.
			content mergeWith: rest.
			self assert: content length equals: 10.
			self assert: content characterLength equals: content string size ]
]

{ #category : 'tests - deltas' }
YTextTest >> testDeltaAfterConcurrentFormatting [

	| texts deltas |
	texts := (self groupOf: 2) texts.
	texts first add: 'abcde'.
	group flush.
	texts first format: self bold from: 1 to: 3.
	texts second format: self bold from: 3 to: 4.
	deltas := OrderedCollection new.
	texts second whenChangedDo: [ :event | event delta isEmpty ifFalse: [ deltas add: event delta ] ].
	group flush.
	self assert: deltas size equals: 1.
	self assert: deltas first isDelta: '[{"retain":3,"attributes":{"bold":true}},{"retain":2,"attributes":{"bold":null}}]'
]

{ #category : 'tests - history' }
YTextTest >> testDeltaAtSnapshotAfterAddition [

	| before |
	document isCollecting: false.
	text add: 'abcd'.
	before := YSnapshot of: document.
	text applyDelta: (self deltaOf: '[{"retain":4},{"insert":"e"}]').
	self assert: (text asDeltaIn: before) isDelta: '[{"insert":"abcd"}]'
]

{ #category : 'tests - history' }
YTextTest >> testDeltaAtSnapshots [

	| first second |
	document isCollecting: false.
	text add: 'abcd'.
	first := YSnapshot of: document.
	text applyDelta: (self deltaOf: '[{"retain":1},{"insert":"x"},{"delete":1}]').
	second := YSnapshot of: document.
	text applyDelta: (self deltaOf: '[{"retain":2},{"delete":3},{"insert":"x"},{"delete":1}]').
	self assert: (text asDeltaIn: first) isDelta: '[{"insert":"abcd"}]'.
	self assert: (text asDeltaIn: second) isDelta: '[{"insert":"axcd"}]'.
	self
		assert: (text asDeltaIn: second since: first changes: [ :kind :id | { ('type' -> kind) } asDictionary ])
		isDelta:
		'[{"insert":"a"},{"insert":"x","attributes":{"ychange":{"type":"added"}}},{"insert":"b","attributes":{"ychange":{"type":"removed"}}},{"insert":"cd"}]'
]

{ #category : 'tests - characters' }
YTextTest >> testDeltaInUnits [

	text add: self robot , 'ab'.
	text applyUnitDelta: (self deltaOf: '[{"retain":3},{"insert":"x"}]').
	self assert: text string equals: self robot , 'axb'.
	text applyDelta: (self deltaOf: '[{"retain":3},{"insert":"y"}]').
	self assert: text string equals: self robot , 'axyb'
]

{ #category : 'tests - characters' }
YTextTest >> testDeltaOfFormattedPairCutInTwo [

	| half characters |
	half := (Character value: 16rFFFD) asString.
	text add: self robot , 'abc'.
	text whenChangedDo: [ :event | characters := event delta ].
	text applyUnitDelta: (self deltaOf: '[{"retain":1},{"retain":2,"attributes":{"bold":true}}]').
	self assert: characters equals: (YDelta new
			 delete: 1;
			 insert: half;
			 insert: half attributes: self bold;
			 retain: 1 attributes: self bold;
			 yourself)
]

{ #category : 'tests - deltas' }
YTextTest >> testDeltaOfPage [
	"Issue 503 of Yjs."

	text applyDelta: (self deltaOf: self pageDelta).
	text applyDelta: (self deltaOf:
			 '[{"retain":90},{"delete":4},{"retain":1,"attributes":{"layout":null,"layout-width":null,"block-id":"block-9d6566a1-be55-4e20-999a-b990bc15e143"}}]').
	self
		assert: (text asDelta asJsonValue at: 42)
		isJson: '{"insert":"\n","attributes":{"block-id":"block-9d6566a1-be55-4e20-999a-b990bc15e143"}}'
]

{ #category : 'tests - characters' }
YTextTest >> testDeltaOfPairCutInTwo [
	"The delta that counts characters says that the old character went and what came for its halves. Whoever applies it to the old text gets the new one. The delta of Yjs says nothing of it."

	{
		{ '[{"retain":1},{"insert":"X"}]'. '{1}X{1}abc' }.
		{ '[{"delete":1}]'. '{1}abc' }.
		{ '[{"retain":1},{"delete":2}]'. '{1}bc' } } do: [ :each |
			| cut old expected characters units |
			cut := YDocument new getText: 'text'.
			old := YDocument new getText: 'text'.
			expected := each second format: { (Character value: 16rFFFD) asString }.
			{
				cut.
				old } do: [ :one | one add: self robot , 'abc' ].
			cut whenChangedDo: [ :event |
					characters := event delta.
					units := event unitDelta ].
			cut applyUnitDelta: (self deltaOf: each first).
			self assert: cut string equals: expected.
			old applyDelta: characters.
			self assert: old string equals: expected.
			self assert: units isDelta: each first ]
]

{ #category : 'tests - deltas' }
YTextTest >> testDeltaOfTable [
	"Issue 474 of Yjs."

	text applyDelta: (self deltaOf: self tableDelta).
	text applyDelta: (self deltaOf: '[{"retain":12},{"insert":"-"}]').
	text applyDelta: (self deltaOf: '[{"retain":13},{"insert":" "}]').
	text applyDelta: (self deltaOf:
			 '[{"retain":12},{"delete":2},{"retain":1,"attributes":{"table-cell-line":null,"list":{"rowspan":"1","colspan":"1","row":"row-pflz90","cell":"cell-20b0j9","list":"bullet"}}}]').
	self assert: text asDelta isDelta: self tableDeltaWithList
]

{ #category : 'tests - embedded objects' }
YTextTest >> testEmbed [

	text applyDelta: (YDelta new
			 insert: { ('linebreak' -> 's') } asDictionary;
			 yourself).
	self assert: text asDelta isDelta: '[{"insert":{"linebreak":"s"}}]'.
	self assert: text size equals: 1.
	self assert: text string equals: ''
]

{ #category : 'tests - embedded objects' }
YTextTest >> testEmbedInheritsNothing [

	text insert: 'ab' at: 1 attributes: self bold.
	text insert: { ('image' -> 'imageSrc.png') } asDictionary at: 2.
	self
		assert: text asDelta
		isDelta:
		'[{"insert":"a","attributes":{"bold":true}},{"insert":{"image":"imageSrc.png"}},{"insert":"b","attributes":{"bold":true}}]'
]

{ #category : 'tests - deltas' }
YTextTest >> testFormat [

	| delta |
	text whenChangedDo: [ :event | delta := event delta ].
	text insert: 'abc' at: 1 attributes: self bold.
	self assert: text asDelta isDelta: '[{"insert":"abc","attributes":{"bold":true}}]'.
	self assert: delta isDelta: '[{"insert":"abc","attributes":{"bold":true}}]'.
	text removeAt: 1.
	self assert: text asDelta isDelta: '[{"insert":"bc","attributes":{"bold":true}}]'.
	self assert: delta isDelta: '[{"delete":1}]'.
	text removeAt: 2.
	self assert: delta isDelta: '[{"retain":1},{"delete":1}]'.
	text insert: 'z' at: 1 attributes: self bold.
	self assert: text asDelta isDelta: '[{"insert":"zb","attributes":{"bold":true}}]'.
	self assert: delta isDelta: '[{"insert":"z","attributes":{"bold":true}}]'.
	text insert: 'y' at: 1.
	self assert: text asDelta isDelta: '[{"insert":"y"},{"insert":"zb","attributes":{"bold":true}}]'.
	self assert: delta isDelta: '[{"insert":"y"}]'.
	text format: { ('bold' -> nil) } asDictionary from: 1 to: 2.
	self assert: text asDelta isDelta: '[{"insert":"yz"},{"insert":"b","attributes":{"bold":true}}]'.
	self assert: delta isDelta: '[{"retain":1},{"retain":1,"attributes":{"bold":null}}]'
]

{ #category : 'tests - deltas' }
YTextTest >> testFormatAtOnce [

	| other expected |
	text add: (String new: 3 withAll: Character lf).
	text format: { ('url' -> 'http://example.com') } asDictionary from: 1 to: 3.
	text format: { ('url' -> 'http://docs.yjs.dev') } asDictionary from: 2 to: 2.
	other := YDocument fromUpdate: document asUpdate.
	expected := '[{"insert":"\n","attributes":{"url":"http://example.com"}},{"insert":"\n","attributes":{"url":"http://docs.yjs.dev"}},{"insert":"\n","attributes":{"url":"http://example.com"}}]'.
	self assert: text asDelta isDelta: expected.
	self assert: (other getText: 'text') asDelta isDelta: expected
]

{ #category : 'tests - characters' }
YTextTest >> testFormatOfCharactersOfTwoUnits [

	| robot |
	robot := self robot.
	text add: (String streamContents: [ :stream | stream << robot << 'ab' << robot ]).
	text format: self bold from: 2 to: 3.
	self assert: text asDelta isDelta: (String streamContents: [ :stream |
			 stream << '[{"insert":"' << robot << '"},{"insert":"ab","attributes":{"bold":true}},{"insert":"' << robot << '"}]' ])
]

{ #category : 'tests - deltas' }
YTextTest >> testFormatOfEmptyLines [

	| json |
	json := '[{"insert":"Text"},{"insert":"\n","attributes":{"title":true}},{"insert":"\nText"},{"insert":"\n","attributes":{"title":true}}]'.
	text applyDelta: (self deltaOf: json).
	self assert: text asDelta isDelta: json
]

{ #category : 'tests - deltas' }
YTextTest >> testFormatOfSeveralLines [

	text add: (String streamContents: [ :stream | stream << 'Test' << String lf << 'Multi-line' << String lf << 'Formatting' ]).
	text applyDelta: (YDelta new
			 retain: 4 attributes: self bold;
			 retain: 1;
			 retain: 10 attributes: self bold;
			 retain: 1;
			 retain: 10 attributes: self bold;
			 yourself).
	self
		assert: text asDelta
		isDelta:
		'[{"insert":"Test","attributes":{"bold":true}},{"insert":"\n"},{"insert":"Multi-line","attributes":{"bold":true}},{"insert":"\n"},{"insert":"Formatting","attributes":{"bold":true}}]'
]

{ #category : 'tests - deltas' }
YTextTest >> testFormatWithFalse [

	| delta |
	text whenChangedDo: [ :event | delta := event delta ].
	text insert: 'abcde' at: 1 attributes: { ('falsy' -> false) } asDictionary.
	self assert: text asDelta isDelta: '[{"insert":"abcde","attributes":{"falsy":false}}]'.
	text format: { ('falsy' -> true) } asDictionary from: 2 to: 4.
	self
		assert: text asDelta
		isDelta:
		'[{"insert":"a","attributes":{"falsy":false}},{"insert":"bcd","attributes":{"falsy":true}},{"insert":"e","attributes":{"falsy":false}}]'.
	self assert: delta isDelta: '[{"retain":1},{"retain":3,"attributes":{"falsy":true}}]'.
	text format: { ('falsy' -> false) } asDictionary from: 3 to: 3.
	self assert: delta isDelta: '[{"retain":2},{"retain":1,"attributes":{"falsy":false}}]'
]

{ #category : 'tests - deltas' }
YTextTest >> testInheritedAttributes [
	"A text typed inside of a bold one is bold. One with attributes of its own has only those."

	text insert: 'bold' at: 1 attributes: self bold.
	text insert: 'er' at: 5.
	text insert: '!' at: 7 attributes: Dictionary new.
	self assert: text asDelta isDelta: '[{"insert":"bolder","attributes":{"bold":true}},{"insert":"!"}]'
]

{ #category : 'tests - deltas' }
YTextTest >> testInsertAndRemove [

	| delta |
	text whenChangedDo: [ :event | delta := event delta ].
	text removeFrom: 1 to: 0.
	text insert: 'abc' at: 1.
	self assert: text string equals: 'abc'.
	self assert: delta isDelta: '[{"insert":"abc"}]'.
	text removeAt: 1.
	self assert: text string equals: 'bc'.
	self assert: delta isDelta: '[{"delete":1}]'.
	text removeAt: 2.
	self assert: text string equals: 'b'.
	self assert: delta isDelta: '[{"retain":1},{"delete":1}]'.
	document transact: [
			text
				insert: '1' at: 1;
				removeAt: 1 ].
	self assert: delta isDelta: '[]'
]

{ #category : 'tests' }
YTextTest >> testKeyThatJavaScriptLosesInFormatting [
	"JSON keeps the key `__proto__`, so the value of an attribute and an embedded object can have it. The bytes are those of Yjs. Version 2 of the format has no JSON, and Yjs loses the key when it reads them."

	| link update there copy json |
	update := ByteArray readHexFrom:
		          '0104010006010174046c696e6b167b225f5f70726f746f5f5f223a34322c2278223a317d8401000161860101046c696e6b046e756c6c850102167b225f5f70726f746f5f5f223a34322c2278223a317d00'.
	json := '[{"insert":"a","attributes":{"link":{"__proto__":42,"x":1}}},{"insert":{"__proto__":42,"x":1}}]'.
	link := YJsonReader valueFrom: '{"__proto__":42,"x":1}'.
	document clientId: 1.
	text := document getText: 't'.
	text
		insert: 'a' at: 1 attributes: { ('link' -> link) } asDictionary;
		insert: link at: 2.
	self assert: document asUpdate equals: update.
	self assert: text asDelta isDelta: json.
	self assert: text copy asDelta isDelta: json.
	there := YDocument new.
	copy := there getText: 't'.
	copy add: 'a'.
	copy whenChangedDo: [ :event | self assert: event delta isDelta: '[{"retain":1,"attributes":{"link":{"__proto__":42,"x":1}}}]' ].
	copy format: { ('link' -> link) } asDictionary from: 1 to: 1.
	self
		assert: ((YDocument fromUpdateV2: document asUpdateV2) getText: 't') asDelta
		isDelta: '[{"insert":"a","attributes":{"link":{"x":1}}},{"insert":{"x":1}}]'
]

{ #category : 'tests - long texts' }
YTextTest >> testManyInsertionsInALongText [
	"The text gets a letter before each one of its second half, and so has them at the even places."

	self assert:
		(self growthOfUpdateWith: [ :length | length to: length // 2 by: -1 do: [ :index | text insert: 'b' at: index ] ]) < 4.5.
	self assert: text size equals: 12001.
	self assert: (text copyFrom: 3997 to: 4003) string equals: 'aaababa'
]

{ #category : 'tests - structure' }
YTextTest >> testManyItems [
	"Each character is an item of its own, as it stands before the one inserted last."

	| other |
	document transact: [ 5000 timesRepeat: [ text insert: '0' at: 1 ] ].
	other := YDocument fromUpdateV2: document asUpdateV2.
	self assert: (other getText: 'text') size equals: 5000
]

{ #category : 'tests - long texts' }
YTextTest >> testManyRemovalsInALongText [

	self assert: (self growthOfUpdateWith: [ :length | 1 to: length // 2 do: [ :index | text removeAt: index ] ]) < 4.5.
	self assert: text size equals: 4000
]

{ #category : 'tests - long texts' }
YTextTest >> testManyUpdatesInOneTransaction [
	"At the end of the transaction the letters become one item. They come from another copy, because the search for the place of a letter goes back over all that were typed in the same transaction, in Yjs too."

	| copy |
	self assert: (self growthOf: [ :length |
				 | updates |
				 copy := YDocument fromUpdate: document asUpdate.
				 updates := OrderedCollection new.
				 document whenUpdatedDo: [ :event | updates add: event update ].
				 length timesRepeat: [ text add: 'b' ].
				 [ copy transact: [ updates do: [ :each | copy applyUpdate: each ] ] ] ]) < 4.5.
	self assert: (copy getText: 'text') string equals: (String new: 8000 withAll: $a) , (String new: 8000 withAll: $b).
	self assert: (self itemsOf: (copy getText: 'text')) equals: 1
]

{ #category : 'tests - structure' }
YTextTest >> testMarkersAfterUpdatesInObservers [
	"Issue 307 of Yjs: updates applied while others are told."

	| texts first second |
	texts := (self groupOf: 2) texts.
	first := group document: 1.
	second := group document: 2.
	first whenUpdatedDo: [ :event | first transact: [ first applyUpdate: event update ] ].
	first whenUpdatedDo: [ :event | second transact: [ second applyUpdate: event update ] ].
	2 timesRepeat: [
			texts first insert: 'a_a' at: 1.
			group flush.
			texts first insert: 's' at: 3.
			group flush.
			texts second insert: 'd' at: 4.
			group flush.
			self assert: texts first string equals: 'a_sda'.
			texts first removeFrom: 1 to: 5.
			group flush ].
	self assertAllSame
]

{ #category : 'tests - structure' }
YTextTest >> testMergeOfManyUpdates [

	| updates |
	updates := OrderedCollection new.
	document whenUpdatedDo: [ :event | updates add: event update ].
	500 timesRepeat: [ text insert: '0' at: 1 ].
	self assert: (YDocument fromUpdate: (YUpdate merge: updates)) asUpdate equals: document asUpdate
]

{ #category : 'tests - structure' }
YTextTest >> testMuchDeletedAtOnce [
	"The marks between the deleted characters are cleaned in one walk. A walk for each character would run into the time limit of the test."

	| other before |
	document transact: [ 50000 timesRepeat: [ text insert: 'x' at: 1 ] ].
	text format: { ('bold' -> true) } asDictionary from: 5 to: 9.
	other := YDocument fromUpdate: document asUpdate.
	before := other stateVectorBytes.
	other getText: 'text'.
	text removeAll.
	other applyUpdate: (document asUpdateSince: before).
	self assertEmpty: (other getText: 'text') string.
	self assert: other asUpdate equals: document asUpdate
]

{ #category : 'tests - structure' }
YTextTest >> testNoFormatLeftInEmptyText [

	text insert: 'ab' at: 1 attributes: self bold.
	text removeFrom: 1 to: 2.
	self assert: (self itemsOf: text) equals: 1
]

{ #category : 'tests - structure' }
YTextTest >> testNoFormatLeftWithinText [

	text add: '1234'.
	text insert: 'ab' at: 3 attributes: self bold.
	text removeFrom: 3 to: 4.
	self assert: (self itemsOf: text) equals: 3
]

{ #category : 'tests - characters' }
YTextTest >> testPairCutInTwo [
	"JavaScript can insert between the two units of a character. Both halves become the character 16rFFFD, in all copies."

	| texts |
	#( '[{"retain":1},{"insert":"hi!"}]' '[{"retain":1},{"delete":2}]' '[{"retain":1},{"retain":2,"attributes":{"bold":true}}]' )
		do: [ :each |
				texts := (self groupOf: 2) texts.
				group disconnect: 2.
				texts first add: self robot , self robot.
				texts first applyUnitDelta: (self deltaOf: each).
				self assertAllSame.
				self assert: texts first string equals: texts second string.
				self assert: (texts first string includes: (Character value: 16rFFFD)) ]
]

{ #category : 'tests' }
YTextTest >> testPairCutWithoutAnUpdate [
	"Yjs does the same: a delta in units that keeps half of a pair cuts it here only. No update tells it, so the copies stay different, although their state vectors are equal. See docs/convergence.md. The messages that count characters cannot do it."

	| rocket halves copy |
	rocket := String with: (Character value: 16r1F680).
	halves := String new: 2 withAll: (Character value: 16rFFFD).
	copy := YDocument new getText: 'text'.
	document whenUpdatedDo: [ :event | copy document applyUpdate: event update ].
	text add: rocket , 'abc'.
	text applyUnitDelta: (self deltaOf: '[{"retain":1}]').
	self assert: text string equals: halves , 'abc'.
	self assert: copy string equals: rocket , 'abc'.
	self assert: copy document stateVector equals: document stateVector.
	text applyUnitDelta: (self deltaOf: '[{"retain":1},{"retain":1},{"insert":"X"}]').
	self assert: text string equals: halves , 'Xabc'.
	self assert: copy string equals: rocket , 'Xabc'
]

{ #category : 'tests - structure' }
YTextTest >> testRandomPositions [

	| random expected |
	random := Random seed: 42.
	expected := String new: 500 withAll: $x.
	text add: expected.
	2000 timesRepeat: [
			| index end word |
			index := random nextInteger: text size + 1.
			end := (random nextInteger: 2) = 1
				       ifTrue: [ index - 1 ]
				       ifFalse: [ text size min: index + 2 ].
			word := String new: (random nextInteger: 5) - 1 withAll: (Character value: 96 + (random nextInteger: 26)).
			text replaceFrom: index to: end with: word.
			expected := expected copyReplaceFrom: index to: end with: word ].
	self assert: text string equals: expected
]

{ #category : 'tests - deltas' }
YTextTest >> testRemoveFormat [

	| texts |
	texts := (self groupOf: 2) texts.
	texts first add: 'Attack ships on fire off the shoulder of Orion.'.
	group flush.
	texts first format: self bold from: 14 to: 20.
	group flush.
	texts first format: { ('bold' -> nil) } asDictionary from: 17 to: 20.
	self assertAllSame.
	texts do: [ :each |
			self
				assert: each asDelta
				isDelta:
				'[{"insert":"Attack ships "},{"insert":"on ","attributes":{"bold":true}},{"insert":"fire off the shoulder of Orion."}]' ]
]

{ #category : 'tests - deltas' }
YTextTest >> testRemoveKeepsAttributes [

	text applyDelta: (self deltaOf: '[{"insert":"Text"},{"insert":"\n","attributes":{"title":true}},{"insert":"\n"}]').
	text applyDelta: (self deltaOf: '[{"retain":4},{"delete":1},{"retain":1,"attributes":{"title":true}}]').
	self assert: text asDelta isDelta: '[{"insert":"Text"},{"insert":"\n","attributes":{"title":true}}]'
]

{ #category : 'tests' }
YTextTest >> testSameTypeTwiceBeforeADocument [
	"A text that is in no document yet can get a type twice, also when it was removed in between. The document refuses the text, and nothing changes."

	{
		[ :new :type |
			new
				insert: type at: 1;
				insert: type at: 1 ].
		[ :new :type |
			new
				insert: type at: 1;
				removeAt: 1;
				insert: type at: 1 ].
		[ :new :type |
			new
				insert: type at: 1;
				attributeAt: 'type' put: type ].
		[ :new :type |
			| subdocument |
			subdocument := YDocument new.
			new
				attributeAt: 'one' put: subdocument;
				attributeAt: 'two' put: subdocument ] } do: [ :each |
			| map new |
			map := YDocument new getMap: 'map'.
			new := YText new.
			each value: new value: YMap new.
			self should: [ map at: 'text' put: new ] raise: YError.
			self assertEmpty: map ]
]

{ #category : 'tests - embedded objects' }
YTextTest >> testTypeAsEmbed [

	| texts delta |
	texts := (self groupOf: 2) texts.
	texts second whenChangedDo: [ :event | delta := event delta ].
	texts first applyDelta: (YDelta new
			 insert: (YMap withAll: { ('key' -> 'val') } asDictionary);
			 yourself).
	self assert: texts first asDelta isDelta: '[{"insert":{"key":"val"}}]'.
	group flush.
	self assert: texts second asDelta isDelta: '[{"insert":{"key":"val"}}]'.
	self assert: delta isDelta: '[{"insert":{"key":"val"}}]'
]

{ #category : 'tests - structure' }
YTextTest >> testTypingIsOneItem [

	1000 timesRepeat: [ text add: 'a' ].
	self assert: text size equals: 1000.
	self assert: (self itemsOf: text) equals: 1
]

{ #category : 'tests - deltas' }
YTextTest >> testUnnecessaryAttributeInDelta [

	| texts deltas |
	texts := (self groupOf: 2) texts.
	texts first
		insert: String lf at: 1 attributes: {
				('PARAGRAPH_STYLES' -> 'normal').
				('LIST_STYLES' -> 'bullet') } asDictionary;
		insert: 'abc' at: 2 attributes: { ('PARAGRAPH_STYLES' -> 'normal') } asDictionary.
	group flush.
	deltas := OrderedCollection new.
	texts do: [ :each | each whenChangedDo: [ :event | event delta isEmpty ifFalse: [ deltas add: event delta ] ] ].
	texts second format: { ('LIST_STYLES' -> 'number') } asDictionary from: 1 to: 1.
	group flush.
	self assert: deltas size equals: 2.
	deltas do: [ :each | self assert: each isDelta: '[{"retain":1,"attributes":{"LIST_STYLES":"number"}}]' ]
]
